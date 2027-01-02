# Scrap Arena: restyling the two certified machines

**A review, not a change.** Issue [#461](https://github.com/BadswormWorkspace/Workspace/issues/461).
No model, game file, cube, mount point, collision, certified rig or passport is
changed. mira-artist holds this document, with astra's art direction and silas's
notes on the files and the cost, all 2027-01-01.

The two machines are the player's wheeled vehicle and the tank of the
[certification passports](certification/) (#415).

**In short.** Restyle both, keeping their outlines. Three separate greys and no
amber is a small job that the files allow. Joints and wear are a separate step:
they show in a studio render and do not pass into the game as the models are
today.

**What was looked at.** Captures of the game and of the debug hangar in
`workspace/2026-12-25_scrap-arena/captures/` (asset store), and the build
scripts: nothing was rendered or built. The three-quarter views of the tank are
from an early stage of the game and were not checked against the certified
version: **check them before drawing the variants**. The view from behind in
`centred-camera-tank-ahead.png` is recent.

## The gap they share

Both were made before the owner approved the player's greys
([Art Bible](art-bible.md#the-players-greys), 2026-12-31) and before cel shading
was dropped. The Art Bible asks for several greys, no emblem, pale edges, cold
white lamps, and materials under realistic light.

## Comparison

| | Vehicle | Tank |
|---|---|---|
| Outline | Strong from the side: big wheels, high cab, turret on a neck, blade at the front | Classic and clear: long hull, faceted turret, long barrel |
| From behind, where the player's camera is | The rear box is one flat slab and hides the rest | The grille rack and the hatch read well |
| Colour | Light and dark grey, well apart | Nearly one pale grey; the three shades do not separate |
| Against the approved greys | The number 07; amber accents | Amber stripes on hull, turret and skirts |
| Colour meanings | Amber is the fortress signal | Amber stripes are close to the orange that warns a tank is about to fire |
| Surface | Panels and small parts already carry detail | Large plain faces, few seams, no wear |

Neither machine has an emblem. The dark square plates with a ring and a cross on
the vehicle are **mount-point markers** and stay. Their ring is `accent`, so it
follows the new accent colour; the Art Bible proposes that a mount point looks
the same on every faction.

## Against the three factions

Both are `adapt` in the [art audit](art-audit.md#step-1-what-the-game-loads),
which reads their shape as fortress. The player belongs to no faction, and the
tank's shape also serves the siege tank and the leader.

| Faction ([Art Bible](art-bible.md#the-factions)) | Vehicle | Tank |
|---|---|---|
| Fortress cities: symmetrical, boxy, large plain faces, equal wheels, track under a straight skirt | The closest: boxy, equal wheels, full arches. The blade is the one Scavenger-like part | The closest: symmetrical, chamfered turret, straight skirt |
| Scavengers: asymmetrical, one oversized part, broken outline | Far: nothing oversized or tied on | Far |
| Martians: one closed curve in overlapping segments | Far | Far |

So for the player the shape stays fortress-like and the greys have to say "not
theirs": no number and none of the fortress amber.

## Recommendation

astra's art direction, which agrees with mira-artist's comparison on both
machines.

### Vehicle: restyle, keep the outline

The player who drives it sees it more than any other machine, and from behind:
almost all the work goes on the rear box, today a flat pale slab that hides the
rest.

- The approved greys by slot: `paint` on the large plates, `panel` on the hood
  and the rear box, `steel` on the frame, bumpers and rims, `accent` on edges only.
- Take off the number 07. No amber anywhere, hubs and lamps included: cold white
  lamps.
- Split the rear box into two or three panels, with one hatch and **one** thing
  strapped on. Many things tied on would say Scavengers.

### Tank: colour and material only, no new part of the outline

The same shape serves the player, the siege tank and the leader, so a changed
outline would change the enemies too; the Art Bible already says that the enemy
gets another base (its decision 5).

- Three greys that separate: hull `paint`, turret `panel`, tracks and grille
  `steel`. Drop the amber stripes.
- Joints and low wear (mud on the tracks, worn edges by the hatch and the grille)
  are a separate step: see below.

Keeping both originals as they are, with their passports, stands in every case,
and keeping one as a legacy model is also a valid answer.

The grey has a known limit: in realistic light it comes close to the Scavengers'
ochre ([Art Bible](art-bible.md#in-realistic-light)). The variants have to be
looked at beside an ochre machine.

## What the files allow (silas)

- The source of each machine is its build script
  (`projects/scrap-arena/art/vehicle/build_vehicle.py`, `art/tank/build_tank.py`).
  The `.blend` files are outputs: a hand edit in them is lost at the next build.
- The module GLBs hold positions and normals only: no UVs, textures or skins.
  Materials are separate slots. The game reads only colour, metallic and
  roughness from them; a texture, decal or glow needs a game change, which is
  frozen. Unreal was not tried.
- **Look only, without touching cubes:** material values, splitting a material,
  decorative parts added to a module while its proxy shapes stay. The amber
  stripes share `accent` with lights, caps, latches and springs: to recolour the
  stripes alone they need a material name of their own, a small script edit.
  The number and the marker crosses share `marking`.
- A new part in a cell of no module joins the nearest cube; one inside another
  module's cube is dropped without an error.
- **Not to be touched:** proxies, build order, thresholds, cube size, module
  origins, designs and mount points, muzzles and barrel lines, wheels. Detail in
  [#432](https://github.com/BadswormWorkspace/Workspace/issues/432).
- The siege tank enemy uses the tank's design, so restyling the tank's files
  would also change an enemy. The greys for the player alone need files of their
  own or a game change. `heavy_cannon` has its own passport and also mounts on
  the vehicle.
- **Passports** bind the hash of the design, of each module and of each model. A
  copy written elsewhere leaves them valid for the originals, and has none of its
  own. Changing an original, materials included, expires its results.
- As written, both scripts overwrite the game's models and the layout: a variant
  must be a copy with its outputs redirected.
- Triangles: the vehicle draws 96,088 of the game test's 120,000; the tank 51,736,
  and the same test wants it below the vehicle.

## Cost

silas's relative sizes, judged and not measured. Hours and render time are
unknown.

| Work | Size, per machine |
|---|---|
| Materials and colours only | S |
| More decorative parts | M |
| Remodelled shells | L or more |
| Concept variants on copies | S for colour only, M with added parts; no cube cutting needed |

Joints and wear that would reach the game need UVs and textures, or modelled
joints, and a game change for textures: **cost unknown.**

## Two variants for each, to make on copies

Decoration and material only. Made since: see [Result](#result).
**A is preferred for both** (astra): what marks the player is a clean body with
no signs.

| Variant | Idea | Vehicle | Tank |
|---|---|---|---|
| **A. Kept in order** | Clean, unmarked, looked after | Flat painted plate, pale edges, dust low down | The same, with joints on the large faces |
| **B. Rebuilt on the road** | Still grey, with a history, and restrained | Two or three plates of a different grey, chipped edges, no spread of rust | Patched skirt sections and soot at the exhaust; no tools on the hull, which would change the outline |

**Beside each picture, say what would pass into the game and what would not**, so
that the owner does not choose a look the files cannot give:

| In the picture | Passes into the game today |
|---|---|
| Greys, metal and gloss values; amber removed | Yes, after a rebuild, which expires the passport of the original |
| Added decorative parts | Yes, within the limits above |
| Joints, dust, mud, chipped and worn edges drawn by a material | No: studio render only |

What the renders must show: A and B with the same camera and light first; a view
from behind at the distance of the game's camera; an ochre machine beside. The
realistic preset, with no outlines; astra prepares the light and the materials,
mira-artist makes the variants.

## Result

Both variants of both machines were made on copies on 2027-01-01, in astra's
render preset, and reviewed privately by astra. **The owner chose A for the
vehicle and for the tank.** It is a choice of look: no model, game
file or passport has changed, and nothing is built yet.

The owner's words, relayed by mira-artist (the chat is not in the repository). On 2027-01-01 at 23:19
(UTC+1) they answered «1.A 2.si 3.A» to these three questions, asked at 23:17:

1. «#461: per veicolo e carro scegli A o B? Astra e io consigliamo A.»
2. «#77: la sagoma ti va bene, così la taglio in cubi? Sì o no.»
3. «#77, colori: A (ocra e rosso degli Scavenger) o B (giallo e blu, come nella issue)? Io andrei su A.»

What was made differs from the table above in places:

- **Vehicle B** has the darker grey on the doors, front deck, nose, rear hatch and
  one locker door, more than two or three plates.
- **Added parts** (hatch, strapped roll, joint strips) are not checked against the
  cube and proxy limits.
- **Vehicle A** moves the bonnet and the rear box to `panel`, and **tank A** the
  turret and mantlet. By material name alone these stay `paint`.
