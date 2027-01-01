# Scrap Arena: the gun's reach, on the gun and on the crosshair

Issue #351, 2027-01-01, by lena. From the owner's play test of the centred
camera, as the producer reported it: "l'arma non segue verticalmente il mouse e
che il mirino arriva in posti dove la mia arma non puo' arrivare". For the
second the owner chose «A» in the producer's chat: when the gun cannot reach,
the crosshair changes and says so; the gun keeps its angles. Built in #351
(`gun_reach.gd`, `crosshair.gd`, `RobotModule.elevation`); the owner has not
tried it.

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

The player's gun turns up and down towards the aim, within its limits, at 90
degrees a second (first value). It tilts about the back end of its barrel; the
vehicle's gun 1 m ahead of it (`trunnion` in the module's data), so that its
barrel clears the turret better (first value; what it looks like is in
`projects/scrap-arena/evidence/gun-reach/`).

- **What is seen is what is hit:** the tilt is part of the module's pose, so
  mesh, colliders, damage lookup and muzzle move together. Agreed with ilan, who
  reviews that code.
- The arc is measured from the untilted gun (`RobotModule.mount_pose`), so
  tilting does not move it.
- A stopped gun stays as it was.
- Enemies' guns do not tilt: it was not asked for.
- Not measured: what moving the colliders every physics tick costs.

## How it is checked

- `test_gun_reach.gd`: the tank and the vehicle, a point too low, too high,
  level, and behind, and behind a stopped turret; where it warns, no shot goes;
  the words read, and go when the gun reaches again.
- `test_gun_tilt.gd`: the barrel follows the aim within its limits, what is
  found and hit at the raised barrel is the barrel, a stopped gun stays, and no
  enemy's gun tilts.
- With the owner: they say why the gun did not fire, without asking.
