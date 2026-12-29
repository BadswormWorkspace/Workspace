# Scrap Arena machine variants: R03, T05 and M04

Design, 2026-12-29, issue #48. Status: proposed, for quinn-qa's review and
the owner's merge.

**Direction.** `projects/scrap-arena/direction.md`, "2026-12-29: three
machines with modules, to choose the road": the owner's decision of
2026-12-29, confirmed to the producer in chat. Pull request #46 records it
and is still open while this document is written. This document follows its
text at `2aa3b2f`.

**What this is.** The module variants of three machines, so that the owner
can choose the road from Blender renders. Mira assembles and renders them in
a later issue, after the bases fix round (#11). This is the visual step:
no game code, no assets, no balance numbers. Damage kinds, ammunition and
numbers are not touched. What the owner chooses comes into the game in a
later plan.

**Counting.** Variants are named, not counted. To count them:
`grep -cE '^\| \*\*(R03|T05|M04)-' docs/scrap-arena/machine-variants.md`.

## Sources

- The machines: `docs/scrap-arena/chassis-candidates.md` (R03, T05, M04).
  R03 and M04 are modelled and approved (`docs/scrap-arena/m2-bases-handoff.md`);
  their ports and anchors are in `projects/scrap-arena/art/r03/r03_layout.json`
  and `art/m04/m04_layout.json`, measured in `projects/scrap-arena/evidence/m2-bases-2.md`
  and `m2-bases-4.md`.
- The modules: `docs/scrap-arena/module-catalog.md`, with the correction
  sheets of `docs/scrap-arena/module-mechanical-review.md` taking precedence.
- The chains: `docs/scrap-arena/module-combinations.md` (C01–C50). Each
  variant says which C chains it reuses.
- The earlier loadouts: `docs/scrap-arena/vehicle-loadout-renders.md` (V01–V06)
  and its review. They are generated images, a starting point and not the
  result. Each variant says which V loadout it continues.
- The rules for modules on bases: `workspace/2026-12-25_scrap-arena/m2-machines-design.md`,
  approved 2026-12-27, with its amendment `m2-occupancy-design.md` in the
  same folder.
- The modules already modelled in Blender: the weapon kit, its review pass,
  the payload kit and the blockouts (`weapon-test-kit.md`, `payload-test-kit.md`,
  `vehicle-assembly-blockouts.md`, `carriage-blockout-review.md`,
  `gimbal-blockout-review.md`).

## How to read a variant

- **ID.** Machine, batch letter, number: `R03-A1` is the first variant of
  R03's batch A. The batch says when mira builds it (see "Order for mira").
- **Mounts and chains.** One line per port used, as
  `port: chain`. The chain runs from the mount toward the payload, as
  `module-combinations.md` writes it; a plus sign is two branches. A00
  couplings sit between female sockets as in the C chains and are not
  written.
- **Role.** What the variant is for in play, in one or two lines. A role is
  an intent for the owner's choice, not a game rule.
- **Look.** What makes it aggressive, and what the model needs for that:
  silhouette first, then the key details.
- **Reuses.** The C chains and V loadouts it continues, or "new".
- **3D check.** What mira must check in Blender before the render is
  trusted, in the mechanical review's terms. "None beyond the common
  checks" means only the checks listed under "Mechanics".

## Mechanics

Every variant keeps these, so that a chosen variant can come into the game
without a redesign:

- **The grid and the ports.** Modules sit on the 0.5 m mounting grid. Ports
  are the square keyed interface, turned in 90° steps; the A00 coupling joins
  two female sockets. A moving joint has a fixed input and a moving output,
  and the payload sits on the output (`module-mechanical-review.md`).
- **Joints two deep at most.** A chain holds at most two moving joints (J08
  to J30), as a yaw joint carrying a pitch joint (M2 machines design, goal
  4). Fixed slots (J01–J07, U06–U11) do not count.
- **Only joints that have a driver.** Motorised rotors, elbows and the gimbal
  aim; free and spring hinges swing with inertia; the recoil slide is driven
  by its weapon (goal 4). No variant uses the joints the M2 design leaves out
  for lack of a driver: slides and telescopic slides (J20, J21, J22), the
  ratchet (J19), the universal and ball joints (J27, J28) and the breakaway
  coupling (J30). Where a variant reuses an earlier chain that has one (C04,
  C11, C15, C36, C44, C49), it takes only that chain's payload, on a driven
  or fixed part.
- **The base is locked.** No variant adds wheels, tracks, feet or suspension
  (U24–U26, J24–J26): locomotion belongs to the base.
- **Skin goes on anchors, not on ports.** The armour tile, wedge, skirt plate
  and shield panel (U01, U02, U04, U05) are skin pieces on anchors and
  hangers; the spaced armour cage and the roof rack (U03, U09) are skin
  supports. A variant lists them under "Look" when they matter to its
  silhouette.
- **Nothing in a moving sweep.** No payload or skin in the wheels' steering
  and travel, the tracks' run, the legs' stride or a joint's range. In a
  joint's range, a piece shortens the joint's arc instead
  (`m2-occupancy-design.md`); a variant's render shows the arc it keeps.
- **Utility acts through what the game has.** Mass, armour, repair, salvage
  and light. A module whose function needs power, heat or sensing (U13–U17,
  U27, U30) is shown for its look only; its function waits (goal 6).

**Common checks for every variant**, as the mechanical review asks: socket
transforms and engagement, travel end points and the poses between them, the
payload on the moving body, the centre of mass, and clearance against the
base's own moving parts. A variant's "3D check" adds what is particular to
it.

## The look

From the owner on 2026-12-29: machines and weapons detailed, with realistic
and believable shapes and mechanics, and aggressive. The rendering stays the
cel shading "wasteland" chosen on 2026-12-26 (`projects/scrap-arena/README.md`):
"realistic" means the models, not the rendering. Nothing here changes the
style. What the models need to read that way:

- **Mass forward.** Weapons and blades lead the machine. Payloads sit ahead
  of or above the driver's line, and their working edge faces the way the
  machine moves.
- **Working mechanics shown.** Pins, bearings, hydraulic rams, recoil
  springs, cable runs and bolted flanges are modelled as parts, large enough
  to read at the cel shading's three bands. A joint shows its fixed body and
  its moving body as separate shapes.
- **Real source objects stay recognisable.** A shovel stays a shovel, a door
  stays a door (as the V05 review found for W32 and W37).
- **Edges that work.** Blades, teeth, cleats and wedged armour give the
  aggression, because they are working parts. Added spikes are not proposed:
  R03 was approved without hub spikes (handoff, "The owner's limits on
  R03").
- **Few, strong silhouettes.** Each variant has one dominant payload, and at
  most one secondary. Skin does not hide the base (the M2 anti-goal "too much
  clutter").
- **The finishes by level stay.** L1 scrap, L2 clean industrial, L3 painted:
  the same geometry with different material parameters (M2 constraint).

## R03, the fast car

The approved R03: a four-wheel wasteland raider, 4.76 × 2.60 m, with two
pointed front pods, a red armoured helm and a large rear engine on 0.70 m
tyres. Forward is −z. Its free ports, from `r03_layout.json` and
`evidence/m2-bases-2.md`:

| Port | Type | Position (m) | Faces | Note |
|---|---|---|---|---|
| `front` | `r03_chassis` | (0, 0.60, −2.32) | −z | The prow plate between the pods, above the ram |
| `top` | `r03_helm` | (0, 1.88, 0.61) | +y | The plinth on the helm's ridge |
| `left`, `right` | `r03_helm` | (∓0.62, 0.72, 0.25) | ∓x | The helm's flanks, 0.38 m inside the grid face, between the axles |
| `rear` | `r03_engine` | (0, 1.04, 2.20) | +z | The engine's rear face |

Its skin anchors: the helm's roof, the engine's faces and roof, the chassis's
faces, and hangers on the chassis and the engine for skirts.

What every R03 variant must keep clear: the front wheels' steering sweep
(the front ball joints already sit inside the carrier's keep-clear volume,
handoff "Keep-clear"), the rear tyres' travel, and the low ground line at
speed.

### Batch A: modules already modelled

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **R03-A1** Raider gun | `top`: J08 → J16 → W01. Skin: U04 skirts on the rear hangers | All-round chaser: fires on the move at anything in its front arc | The gun sits low on the ridge with its muzzle over the visor line. W01's receiver and side cover read as a gun, not a pod (the V01 review's limit). The skirts hang outboard of the rear tyres | C01, V01 | The C01 rig stood higher than the board's low mount on the trial R03: lower the J16 supports or accept the height in the render |
| **R03-A2** Rocket sprinter | `top`: J09 → W17 (the 3×2 review model) | Burst and run: one volley, then away at speed | A boxy pod over the helm, its face plate and side covers dark against the red helm; the pedestal's drive casing shows | C17, V06 (its pod) | The pod's back blast and the six paths clear the helm and the engine's organ pipes across the pedestal's arc |
| **R03-A3** Shovel nose | `front`: J16 → W32 | Ram and chop: drives into a target and brings the blade down on it | Low and wide at the prow: the concave ribbed blade raised over the pods like a scorpion's sting, its bolted edge facing forward. The roof stays clean, so the car reads as a wedge | C32, V05 (its shovel) | The swing clears the pods and the front wheels at full steer, and the blade's lowest pose stays off the ground |
| **R03-A4** Dune mortar | `top`: J08 → J16 → W05 | Indirect fire: lobs over cover, then moves before the reply | The four upward cells stand above the helm, the tallest R03 silhouette. The elbow tilts them forward, never past the visor | C05, the W05 T05 trial | The cells' axes clear the helm at the elbow's low end |
| **R03-A5** Recoil lancer | `top`: J23 → J03 → W09 | A glass cannon: the heavy impact cannon on the light car, aimed by steering | The cast housing runs along the ridge, its short face ahead of the visor; the recoil spring and the rear anchor show. Heavy gun, light car: the contrast is the look | C09, V04 (its gun) | Recoil travel stays on the ridge; the centre of mass on the light car; C09's longitudinal rail (the carriage blockout) |

### Batch B: new modules with no joint of their own

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **R03-B1** Signpost jouster | `front`: U06 → J01 → W31. Skin: U02 wedges on the chassis faces | High-speed lance: hits at the end of a straight run | A long road sign and post far ahead of the prow, braced to the beam with straps and bolts; the sign's face is a bent, holed plate. The longest R03 | C31 | The lance's backing at the module connection (load review for a long head) |
| **R03-B2** Scythe car | `left`: U11 → W39 and `right`: U11 → W39 | Sideswipe: cuts what it passes, a chariot of sickles | Two curved sickles low between the axles, sweeping back, on gusseted brackets; the widest R03, low to the ground | New | The blades clear the front wheels at full steer and the rear tyres at full travel; the ground line over bumps |

### Batch C: new moving or heavy modules

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **R03-C1** Engine flail | `rear`: U11 → J16 → W35 | Drift and swing: the flail whips round in hard turns | An engine block on a heavy chain hangs off a rear bracket; its weight pulls the silhouette back and down, opposite to every other R03 | C35 | The chain path and the block's swing clear the rear tyres and the engine; load review on the rear face |
| **R03-C2** Side hook | `right`: U11 → J16 → W42 | Snag and tear: hooks a passing machine and rips its skin | Asymmetric: one ship's anchor on an arm off the right flank, hook turned forward. The left flank is bare | C42 | The hook's arc clears the right front wheel at full steer; load review for one-sided mass |
| **R03-C3** Scrap thief | `top`: J09 → U07 → J17 → U19; `front`: J16 → W14; `rear`: J01 → U20 | Salvager: shoves with the ram blade, lifts scrap with the magnet and runs | A short lattice boom over the helm with the magnet hanging plumb on its free hinge; the folding blade low at the prow; the bin at the tail. A tow-truck raider | C14, C26 (its boom), C49 (its magnet), V02 | The magnet's swing inside the boom's reach; the bin and the boom's sweep; three payloads without clutter |

## T05, the tank

T05 is not modelled yet. From `chassis-candidates.md`: a two-track long
armoured hull with an empty turret ring. The earlier studies used a proxy of
it (`weapon-test-kit.md`, V04 and its W05 alternate). Its mounts are
proposed below for mira, who models the hull on the bases pipeline
(`art/shared/`), as R03 and M04 were.

### Proposed mounts for mira

Positions are intents for mira to set on the grid; the measures are mira's.
Forward is −z, as on R03 and M04.

| Port | Where | Faces | For |
|---|---|---|---|
| `ring` | The turret ring's centre, on the deck's centre line, a little behind the hull's middle | +y | The main payload. The ring stays empty on the base: a yaw joint (J08 or J09) is the turret |
| `glacis` | The upper glacis plate, on the centre line | −z | Blades, rams and cutters ahead of the hull |
| `deck_front` | The deck between the glacis and the ring | +y | A secondary payload ahead of the turret |
| `deck_rear` | The engine deck behind the ring | +y | A secondary payload, cooling and storage |
| `left`, `right` | The hull's sides above the tracks' top run | ∓x | Outriggers; anything here stays above and outboard of the track run |
| `rear` | The rear plate | +z | Spreaders and tow gear |

Skin: face anchors on the glacis, the hull's sides and the deck, and hangers
along the hull's sides for skirts over the tracks (the V04 board's skirts).

**Open for T05's model** (mira's to settle, with the producer where it costs
the plan):

- The hull's measures on the grid. The earlier proxy was a study at its own
  scale, not the game's.
- The turret ring's diameter, and whether the ring itself is a modelled part
  of the base or only a port with a seat.
- The keep-clear volumes: the tracks' run and the turret's sweep over the
  deck. A payload on `deck_front` or `deck_rear` shortens the ring's arc
  (`m2-occupancy-design.md`); the render shows which.
- Whether the side ports clear the tracks' top run at the hull's height, or
  need an outrigger in every chain (as written below).
- The hull's own aggression: a sloped glacis, track shoes with cleats (as
  the review pass modelled them), towing lugs and recessed lamps.

### Batch A: modules already modelled (after the hull)

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **T05-A1** Recoil battery | `ring`: J08 → J23 → J03 → W09. Skin: U04 skirts, U01 tiles on the glacis | Heavy line gun: slow traverse, hard hits at range | The long horizontal siege silhouette of V04, now on a turning ring: the cast W09 housing, the recoil spring and the rear anchor over the deck | C09, V04 | Recoil travel and the turret's sweep clear the engine deck; the bracket and spring attachment the V04 review left open |
| **T05-A2** Mortar carrier | `ring`: J08 → J16 → W05; `deck_front`: J09 → W01 | Artillery behind the line, with a gun for close defence | Four tall cells on the turret, a small gun forward: a stepped silhouette, high at the back | C05, C17 (its pedestal), the W05 T05 trial | The front gun's arc against the turret's sweep |
| **T05-A3** Missile tank | `ring`: J08 → J16 → W17; `deck_rear`: J09 → W17 | Burst volleys at range from two pods | Two boxy pods, one on the turret and one higher at the back; the 3×2 faces dark and recessed | C01 (its joints), C17, V06 (its pod) | The rear pod's paths clear the turret at every yaw: the V06 trial found paths blocked when its pod turned inward |
| **T05-A4** Disc tank | `ring`: J08 → J16 → W04. Skin: U02 wedges on the glacis | Ricochet: throws discs that cut along walls and decks | A low, flat turret with the orange-ringed disc and its stack exposed at the front edge; wedged armour makes the hull read as a blade | C01 (its joints), C04 (its disc) | The disc's exit clears the glacis at the elbow's low end |

### Batch B: new modules with no joint of their own

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **T05-B1** Dozer breacher | `glacis`: J16 → W43; `ring`: J08 → J16 → W01 | Ploughs through walls and cover, with a gun over the blade | A wide grader blade across the whole front, raised on its elbow like a dozer's, with hydraulic rams drawn; a small turret gun behind it | C43, C01 | The blade's raised pose and the gun's low end; the blade clears the tracks' front idlers |
| **T05-B2** Ram tank | `glacis`: U06 → J01 → W36; `ring`: J09 → W02. Skin: U02 wedges | Battering ram: drives through, then shotguns what it meets | A wooden beam with a steel rail buffer far ahead of the glacis, banded with straps; the hull wedged | C31 (its beam and plate), C36 (its ram, fixed) | W36's axial support path (the review's condition) |
| **T05-B3** Road saw | `glacis`: J16 → W18 | Close-in shredder: lowers the twin discs into what it drives over | Two large discs at the front on a lowering arm, like a road saw: guards over the top halves, teeth showing below | C18 (its cutter, on an elbow here) | The discs' working envelope beyond the support footprint; the lowest pose against the ground and the tracks |
| **T05-B4** Scrap layer | `rear`: U11 → W16; `ring`: J08 → J16 → W21 | Area denial: leaves scrap behind and lobs debris ahead | A spreader hopper behind the hull and a magnetic lobber on the turret; a cargo-hauler profile turned weapon | C16, C21 | The spreader's discharge projects beyond the rear plate; the lobber's overhead envelope |

### Batch C: new moving or heavy modules

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **T05-C1** Wrecking crane | `ring`: J09 → U07 → W26 | Demolition: swings the ball into buildings and machines | A long lattice boom off the turret with a wrecking ball on its chain; the tallest and longest T05. Counterweight shape at the boom's root | C26 | The ball's free swing envelope against the hull and the tracks; the boom's load on the ring |
| **T05-C2** Demolition excavator | `ring`: J08 → J16 → U07 → W44 | Grab and crush: bites into structures and machines | An excavator's boom and crusher on tank tracks: the bucket halves with teeth, hydraulic rams along the boom | C44 (its jaws, on a fixed boom) | Both jaw halves clear; the boom's lowest pose against the glacis; centre of mass with the boom out |

## M04, the mech

The approved M04: a reverse-knee biped with a headless cockpit tub, 2.0 m
square from 3.0 m to 4.5 m high, and no arms. Its legs are the base; its
free ports, from `m04_layout.json` and `evidence/m2-bases-4.md`:

| Port | Position (m) | Faces | Note |
|---|---|---|---|
| `chest` | (0, 3.42, −1.03) | −z | On the chest plate, under the visor |
| `back` | (0, 3.60, 1.28) | +z | On the back pack's rear face |
| `top` | (0, 4.35, −0.25) | +y | On the deck inside the rim, ahead of the hatch |
| `shoulder_left`, `shoulder_right` | (∓1.12, 4.05, −0.15) | ∓x | On the shoulder blocks, for an arm add-on |
| `hip_left`, `hip_right` | (∓1.075, 3.25, 0.25) | ∓x | On the hip plates, above the thighs' hip pins |

The tub carries skin anchors on its faces, edges and deck.

**Arms from modules.** M04 has no arms, so an arm is built on a shoulder: a
joint whose axis is the port's normal gives the shoulder's pitch, and an
elbow gives a second bend. A J08 on a shoulder turns about the shoulder's
axis, as a trunnion; batch A uses it because it is modelled. J10, the
catalogue's side rotor, is the purpose-made part for the same motion if the
owner prefers it later.

What every M04 variant must keep clear: the legs' stride at the joints'
limits (M04's keep-clear box covers the thigh and shin, not the foot:
handoff M6), and the hatch on the deck.

### Batch A: modules already modelled

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **M04-A1** Shoulder pods | `shoulder_left`: J08 → W17 and `shoulder_right`: J08 → W17 | Missile walker: volleys from both shoulders, then turns on the spot | Two boxy pods high on the shoulders, faces forward, pitching on visible trunnions: the classic walker profile | C17 (its pod), V06 | Pitch on the side port (J08 as a trunnion); the pods' back blast clears the tub |
| **M04-A2** Chin gunner | `chest`: J03 → J08 → J16 → W01 | Agile gunner: a gun under the visor that tracks while the mech walks | C01 hung upside down under the chest plate, like a gunship's chin turret; the gun's barrel shroud forward of the visor | C01, V01 (its gun) | The inverted rig clears the thighs and knees at full stride; J03's cantilever load |
| **M04-A3** Breacher | `shoulder_right`: J08 → J16 → W32; `shoulder_left`: J08 → J15 → W37 | Melee breacher: shields with the door and chops with the shovel | Asymmetric arms: the ribbed shovel on the right, the car door with its window grid on the left. V05's character on M04 | V05, C32, C37 | Both arms against the legs at full stride; the door's swing on J15 (it swings with inertia unless it gets a drive) |
| **M04-A4** Walking mortar | `top`: J08 → J16 → W05 | Walking artillery: plants, fires over cover, walks on | Four cells standing up from the deck, the tallest M04; the elbow tilts them forward over the visor | C05 | The cells' axes clear the rim and the hatch at the elbow's low end |
| **M04-A5** Strider cannon | `top`: J08 → J23 → J03 → W09 | A tank turret on legs: heavy hits from height | The cast W09 housing over the cockpit, recoil spring showing; the gun's length forward of the tub makes the mech lean in | C09, V04 (its gun) | Recoil at 4.35 m on a biped: the centre of mass and the recoil's line; the turret's sweep against the shoulder blocks |
| **M04-A6** Spotter gunner | `top`: U10 → J29 → U30; `hip_left`: J08 → W01 and `hip_right`: J08 → W01 | Hunter: watches from the high camera and fires the hip guns | A portal gantry with the camera on the deck, two short guns low at the hips like holstered pistols; tall and narrow | C50, V06 (its sensor), C01 (its gun) | The hip guns against the thighs' swing (the hip ports sit above the hip pins); U30 is shown for its look only |

### Batch B: new modules with no joint of their own

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **M04-B1** Scorpion | `back`: J16 → U07 → W39 | Striker: the tail rises over the cockpit and brings the sickle down ahead | A lattice tail from the back pack curving over the deck, a harvesting sickle at its tip: the most predatory M04 | C39 (its sickle), C26 (its beam) | The strike sector over the deck and the hatch; the exhausts that rise past the rim; load review on the back port |
| **M04-B2** Duelist | `shoulder_right`: J08 → U06 → J16 → W12; `shoulder_left`: J08 → W02 | Close fighter: a saw arm for the kill, a scatter pod to strip skin first | A long right arm with a rotary saw and its guard, a short left shoulder pod: asymmetric | C12 (its cutter), C02 (its pod) | The saw's arc against the left leg and the tub; the disc's rotation is internal to W12 |

### Batch C: new moving or heavy modules

| ID | Mounts and chains | Role | Look: what the model needs | Reuses | 3D check |
|---|---|---|---|---|---|
| **M04-C1** Grappler | `shoulder_left`: J08 → U06 → J16 → W15 and `shoulder_right`: J08 → U06 → J16 → W15 | Grabs a machine and holds it for the others, or tears its skin off | Two long arms with claws, reaching forward and down: a mantis-like profile | C15 (its claw, on an elbow here) | Both claws' working envelopes; the arms against the legs and each other |
| **M04-C2** Demolisher | `shoulder_left`: J08 → U06 → J16 → W13; `shoulder_right`: J08 → U06 → J16 → W11 | Takes buildings apart: hammers with one arm, crushes with the other | Real demolition tools: a hydraulic hammer and a crusher jaw with teeth, hoses along the arms | C11 (its jaw, fixed arm), C13 | Both tools' moving parts and strike sectors; centre of mass with both arms out |
| **M04-C3** Flail spinner | `shoulder_left`: U11 → J16 → W45 and `shoulder_right`: U11 → J16 → W45 | Turns on the spot and sweeps everything round it | Two steel baskets of debris on chains, hanging off outriggers; the widest M04 | C45 | The chains' free swing against the legs and the tub; load review on the shoulders |

## Order for mira

Each machine's batches go in letter order. Within a batch, mira assembles
and renders the variants together, so that each batch is one lineup.

- **A: modules already modelled.** Only modules that exist as Blender models
  today: the weapon kit and its review pass (W01, W04, W05, W09, W17, W25,
  W32, W37), the payload kit (U18, U20, U27, U29) and the rigs C01 (J08,
  J16), C04 and C09 (J03, J22, J23), C49 (J09, J16, U19) and C50 (U10, J29,
  U30), with the J09 pedestal and the J15 hinge of the review pass. The work
  is the fit on the base. The skin pieces some variants list (U01, U02, U04)
  are not modelled yet: they come with the M2 skin batch, and until then the
  render shows the variant without them and says so.
- **B: new modules with no joint of their own.** Beams, brackets and
  weapons whose moving parts are internal (W12, W18), modelled once and
  reused.
- **C: new moving or heavy modules.** Booms, flails, jaws and suspended
  payloads, with the load reviews their checks name.

**First for each machine:**

- **R03:** batch A, starting with R03-A1, which repeats the V01 trial on the
  approved R03 and calibrates the others.
- **T05:** the hull, with the ports above, before any variant. Then batch A,
  starting with T05-A1, the V04 loadout on the modelled hull.
- **M04:** batch A, starting with M04-A3, which carries V05's character to
  M04 and tests the arms from modules that four other variants use.

**Renders.** Each variant in the wasteland cel look, at L2, from the views
the bases were judged from (front, side, three-quarter), plus one pose at a
joint's limit. In each batch, the first variant is also rendered at L1 and
L3, to show the finishes on that machine. Mira chooses the cameras and the
lineup.

Where a check in a variant's "3D check" fails, mira records it with the
render and the variant goes to the owner with its limit stated, as the
earlier reviews did.

## What this changes

- Nothing in the game, the code or the assets.
- `projects/scrap-arena/direction.md` is unchanged; pull request #46 records
  the direction this document follows.

## Not in this design

- Balance, damage kinds, ammunition and any number used by the game.
- Which variant enters the game, and how: the owner chooses from the
  renders, and a later plan brings the choice in.
- R07: the bases plan still brings it into the game; it is not one of the
  three machines.
- Joints without a driver and added locomotion: see "Mechanics".
