# Scrap Arena: restyling the two certified machines

**A review, not a change.** Issue [#461](https://github.com/BadswormWorkspace/Workspace/issues/461).
No model, game file, cube, mount point, collision, certified rig or passport is
changed. mira-artist holds this document. The visual comparison is here, 2027-01-01;
astra's art direction and silas's notes on the files and the cost are not in it yet.

The two machines are the player's wheeled vehicle and the tank of the
[certification passports](certification/) (#415).

**What was looked at.** Captures of the game and of the debug hangar in
`workspace/2026-12-25_scrap-arena/captures/` (asset store): nothing was rendered.
The three-quarter views of the tank are from an early stage of the game and were
not checked against the certified version; the view from behind in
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
| Against the approved greys | Emblem plates and a number; amber accents | Amber stripes on hull, turret and skirts |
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

mira-artist's, from the picture side; astra's opinion for each machine comes next.

- **Vehicle: restyle, keep the outline.** Take off the emblem plates and the
  number, turn amber into pale grey edges with cold white lamps, and break the
  rear slab with decorative seams, a hatch or stowed gear that stays inside its
  volume. It is the machine the player looks at for the whole game.
- **Tank: restyle colour and material only.** Keep the shape. Give hull, turret
  and running gear three greys that separate, drop the amber stripes, add seams
  and wear where feet, branches and mud would reach.
- **Keep both originals** as they are, with their passports. Keeping either one
  as a legacy model is also a valid answer.

The grey has a known limit: in realistic light it comes close to the Scavengers'
ochre ([Art Bible](art-bible.md#in-realistic-light)). The variants have to be
looked at beside an ochre machine.

## Two variants for each, to make on copies

Decoration and material only. Not made yet: they wait for a free render window.

| Variant | Idea | Vehicle | Tank |
|---|---|---|---|
| **A. Kept in order** | Clean, unmarked, looked after | Flat painted plate, pale edges, dust low down | The same, with new seams on the large faces |
| **B. Rebuilt on the road** | Still grey, but with a history | Plates in different greys, as if replaced; chipped edges, stowed gear on the rear box | Patched skirt sections, soot at the exhaust, tools strapped on the hull |

**Estimated cost:** unknown.
