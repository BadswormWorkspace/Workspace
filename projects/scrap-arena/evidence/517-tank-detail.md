# The enemy tank with more detail (#517)

mira-artist, 2027-01-02. A separate model for Unreal. The tank of the Godot game, its recipe, its layout and
its models are not changed, and neither is the cannon of the player's vehicle in Godot.

- **Recipe:** [build_tank_detail.py](../art/tank/detail/build_tank_detail.py), beside
  [build_tank.py](../art/tank/build_tank.py), which it runs and does not write.
- **Model and pictures:** in the asset store, not in Git: `art/tank/detail/tank.blend`, `models/` and
  `renders/` (before and after from the same cameras, and the sheet shown to the owner).
- **Fictional art** for the game's own machine.

## What is different

- **Turret:** two large plates on each side that follow its edges, a recess for the smoke dischargers, stowage
  on one side only, plates on the front faces, a skirt, roof plates with one joint, a second hatch, lifting
  eyes and a periscope guard.
- **Cannon** (the same model as the tank's and, in Unreal, the vehicle's): a tapered eight-sided mantlet with
  side caps in place of the box, and a low cradle under it. The mantlet now touches the rest of the tank.
- **Glacis, hull, engine deck:** one front plate, fender lips, headlamps with their guards, side sheets with two
  joints, a tow cable and two tools on the right side, a grille frame and a rear access plate.
- **Stripes:** the recipe keeps them in the accent material. The pictures hide them and use greys: a choice of
  those renders, made by a local script on a render preset that is not in the repository.

## Checks, on 2027-01-02

- **The recipe gives the approved model:** the GLB files built by the committed recipe are byte for byte the
  ones the pictures were rendered from.
- **Cubes:** the recipe stops unless the layout it makes equals `art/tank/tank_layout.json`.
  `python check_cubes.py` finds the same cube names in every module.
- **Removing one cube at a time** (`check_cubes.py`, about 4 cm of tolerance): in the detailed tank nothing
  hangs with all cubes in place; 17 of 340 cubes leave something hanging when removed, all under 0.5 m2. In
  the game's tank the cannon already hangs apart (7.52 m2), and 29 cubes leave something hanging.
- **Triangles**, by module: turret ring 1744, heavy cannon 3692, turret 18942, glacis 6606, engine deck 5328,
  track 15502 (two on the tank), hull 17564.

## The owner's yes

2027-01-02, in mira-artist's chat, which is not in the repository, shortly before 07:34 local time. The first
of two questions was «Il carro rifatto va bene così?», with the before and after sheet; the answer was
«1 si 2 si» (the second question was another matter). The message that had asked it just before said «Il sì vale
per l'aspetto. Il passaggio a Unreal e la certificazione del modello nuovo restano da decidere, con otto.»

Then, on Discord, to the same question sent by mira-artist (`bb6d5293`, «Il carro rifatto va bene così? (sì/no)
Il cannone è lo stesso anche sul tuo veicolo.»), the owner answered «si va bene».

The yes is for the look. The certification of the tank is of the original model only.

## Not done

- No import into Unreal, and no certification of the new model.
- The cradle under the mantlet: in Godot the cannon's elevation limits the shot and does not move the model. If
  the cannon really elevates in Unreal, the cradle has to stay still and it has to be tested that the mantlet
  does not enter it.
