# Scrap Arena: restyling the two certified machines

**A review, not a change.** Issue [#461](https://github.com/BadswormWorkspace/Workspace/issues/461).
No model, game file, cube, mount point, collision, certified rig or passport is
changed. mira-artist holds this document. It has the visual comparison and astra's
art direction, 2027-01-01; silas's notes on the files and the cost are not in it
yet.

The two machines are the player's wheeled vehicle and the tank of the
[certification passports](certification/) (#415).

**What was looked at.** Captures of the game and of the debug hangar in
`workspace/2026-12-25_scrap-arena/captures/` (asset store): nothing was rendered.
The three-quarter views of the tank are from an early stage of the game and were
not checked against the certified version: **check them before drawing the
variants**. The view from behind in `centred-camera-tank-ahead.png` is recent.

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
| Against the approved greys | Emblem plates and the number 07; amber accents | Amber stripes on hull, turret and skirts |
| Colour meanings | Amber is the fortress signal | Amber stripes are close to the orange that warns a tank is about to fire |
| Surface | Panels and small parts already carry detail | Large plain faces, few seams, no wear |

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
theirs": clean of emblems, and none of the fortress amber.

## Recommendation

astra's art direction, which agrees with mira-artist's comparison on both
machines.

### Vehicle: restyle, keep the outline

The player who drives it sees it more than any other machine, and from behind:
almost all the work goes on the rear box, today a flat pale slab that hides the
rest.

- The approved greys by slot: `paint` on the large plates, `panel` on the hood
  and the rear box, `steel` on the frame, bumpers and rims, `accent` on edges only.
- Take off the emblem plates and the number 07. No amber anywhere, hubs and lamps
  included: cold white lamps.
- Split the rear box into two or three panels with true joints, one hatch and
  **one** thing strapped on. Many things tied on would say Scavengers.

### Tank: colour and material only, no new part of the outline

The same shape serves the player, the siege tank and the leader, so a changed
outline would change the enemies too; the Art Bible already says that the enemy
gets another base (its decision 5).

- Three greys that separate: hull `paint`, turret `panel`, tracks and grille
  `steel`. Drop the amber stripes.
- Joints only as relief in the material. Low wear: mud on the tracks, worn edges
  by the hatch and the grille.
- The greys are for the player's tank only: no enemy is mostly grey.

Keeping both originals as they are, with their passports, stands in every case,
and keeping one as a legacy model is also a valid answer.

The grey has a known limit: in realistic light it comes close to the Scavengers'
ochre ([Art Bible](art-bible.md#in-realistic-light)). The variants have to be
looked at beside an ochre machine.

## Two variants for each, to make on copies

Decoration and material only. Not made yet: they wait for a free render window.
**A is preferred for both** (astra): what marks the player is a clean body with
no signs.

| Variant | Idea | Vehicle | Tank |
|---|---|---|---|
| **A. Kept in order** | Clean, unmarked, looked after | Flat painted plate, pale edges, dust low down | The same, with joints on the large faces |
| **B. Rebuilt on the road** | Still grey, with a history, and restrained | Two or three plates of a different grey, chipped edges, no spread of rust | Patched skirt sections and soot at the exhaust; no tools on the hull, which would change the outline |

What the renders must show: A and B with the same camera and light first; a view
from behind at the distance of the game's camera; an ochre machine beside. The
realistic preset, with no outlines; astra prepares the light and the materials,
mira-artist makes the variants.

**Estimated cost:** unknown.
