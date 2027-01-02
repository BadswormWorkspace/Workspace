# Scrap Arena: the Art Bible

Issue #215, astra, 2026-12-31; style revised on 2027-01-01 (#404). **Status: proposed.** The owner approved the
artistic direction on 2026-12-31, in a private document (**[Direction]** below).
This document puts it in order, adds what is
needed to work from it, and marks which is which:

- **[Direction]** the owner decided it, in the direction handed to the art
  director on 2026-12-31. That document is private and not in the repository, so
  only the owner can confirm these points against it.
- **[Approved]** the owner decided it, in the document of the repository named
  beside it.
- **[Proposed]** the art director's reading or addition. It binds nobody until
  the owner approves this document.
- **[Open]** a decision for the owner, listed with a recommendation under
  [Decisions for the owner](#decisions-for-the-owner).

Nothing is remade, recoloured, moved or deleted because of this document. What
it would mean for the assets that exist is in
[the proposed audit](art-audit.md).

The approved boards are private and are not in the repository. They are named
here only so that who has them can follow: `01-Citta-Fortezza`,
`02-Terre-di-Mezzo`, `03-Marziani`, `Comparativa-Famiglie` (roles by faction)
and `Tre-Locomozioni-v2` (locomotion by faction, which replaces its first
version). They are visual explorations: they set the direction and are not
models to reproduce. The faction boards of #209 are mira-artist's and are not
repeated here.

## The world

**[Direction]** Humans are besieged by Martian invaders, who are human too and
more advanced. Three factions compete for control. The player belongs to none.

| Faction (working name) | In Italian | In one line |
| --- | --- | --- |
| Scavengers | Recuperatori | They make machines out of what others left |
| Fortress cities | Città-fortezza | They make machines in series, to hold a position |
| Martians | Marziani | They make machines that move like animals |

**[Direction]** There are three families of landscape: the fortress cities; the
wild and abandoned lands between them, which are not only desert (woods,
industrial marshes, mountains, motorways, ruins); the Martian outposts and
camps.

## How it is drawn

**[Approved]** on 2027-01-01 (`projects/scrap-arena/direction.md`, pull request #397,
as mira-artist relayed it from Discord, `f15240a8`): the cel shading goes, in the game too. "Forse
lo useremo sui mezzi, ma per ora niente". Renders follow the owner's preset of the
same day, written there word for word: realistic materials and light, believable
scale, no plastic look, no strong glow, no uniform rust.
How to make and approve one: [making a photorealistic render](art-bible-renders.md).

This replaces the "wasteland" look of 2026-12-26. The Godot game keeps that look
while it is frozen (#399): nothing in it is redone. When and in which engine the new
one is built is not decided here.

**[Proposed]** Realistic is the surface and the light. The shapes stay bold, and a
faction is still told by its outline. In short, for whoever makes an asset:

- **Shape first, then light and dark, then colour, then detail.**
- **A surface tells what it is made of** before what colour it is: painted plate,
  bare iron, rubber, ceramic. See [Surfaces](#surfaces).
- **Light is not a material.** Do not paint highlights or shadows into a colour: with
  realistic light they would be there twice.
- **The light belongs to the place**: see [Environments](#environments).

### What the cel shading did, and what does it now

Every rule here that leaned on it. **[Proposed]**, except the style itself.

| Before | Now |
| --- | --- |
| Three hard bands of light | Sun, sky and light that bounces, on materials with their own gloss |
| Dark brown outlines hold the shape | A light edge on every plate, a dark gap between parts, a shadow where it touches the ground, a ground darker than the machine |
| Purple shadows everywhere | The shade takes the colour of the sky of that place |
| One flat colour for each slot, no photographic texture | One **material** for each slot. Its main colour is still the one of the [palette](#colour). Fine texture is allowed for gloss, scratches and dirt; it never changes the hue of the whole |
| Flat wear with a hard edge | Wear with a cause and a place: see [Surfaces](#surfaces) |
| A detail no outline or band shows at 10 m is not worth its triangles | At 10 m a metre is 77 pixels: modelled from about 5 cm up, in the texture below that |
| No texture for a livery | Allowed; one small sheet shared by all, emblems included |
| Every colour judged through the bands (`check_palette.py`) | That check holds for the Godot game. `check_places.py` gives a first estimate in realistic light |
| A cut cube shows a flat face | It shows the broken material: torn plate, pale fracture, grey primer. The cubes stay |
| Flat pale band on a Martian shell, flat bands on fortress paint ([supplement](art-bible-modules-and-effects.md)) | A narrow highlight that runs along the curve; a dull, even sheen on a flat plate |
| Fire, smoke, dust and chips in hard bands | Each like the thing it is: see [Effects](#effects) |

The plans and designs of the Godot game that ask for "the cel look" describe that
game and stay as they are.

## Three axes that do not mix

**[Direction]** A machine is a faction, a role and a locomotion. They are
independent: every faction can use wheels, tracks and limbs. There is no other
locomotion, and nothing hovers.

**[Direction]** Quality is a separate thing, and must not be mistaken for a
faction.

| What the player asks | What answers | What must not answer |
| --- | --- | --- |
| Whose is it? | Shape and hue | Finish, rank |
| What does it do? | Proportions and the main tool | Hue |
| How does it move? | Wheels, tracks or limbs | Faction |
| How good is it? | Finish: condition, precision, trim | Hue |
| How hurt is it? | Missing cubes, darkening, soot, smoke | Finish |

Roles are examples, not a final list: scout (low, long, light front), assault
(weight forward), heavy (wide, low centre), support (tall kit, a boom, a rack
or a mast).

## The factions

Weapons are preferences, not exclusives: any module can be recovered and
mounted by anyone, by the rules of the game.

### Scavengers

- **[Direction]** Raw and self-made: bent and welded sheet, exposed joints,
  mechanics in sight, stolen technology adapted by hand, even advanced. Rust,
  ochre, red primer, hand-painted signs. Convoys, mobile workshops, communities
  in old infrastructure. Opportunist and unpredictable; ram, demolition,
  contact, improvisation.
- **[Proposed] Shape.** Asymmetrical. One oversized part (a wheel, a blade, a
  jaw, a boom) on a body that was something else before. Broken outline: spikes,
  stacks, cages, things tied on. The joint is always visible.
- **[Proposed] Construction.** Every plate has an origin: a door, a sign, a tank
  wall. Weld beads and bolts sit at the seams, never in the middle of a plate. A
  stolen module keeps the colour of whoever made it.
- **[Proposed] Movement.** Late and heavy. Parts shake, overshoot and settle.
- **[Proposed] Detail level.** `detail-target.md`, for this faction only: it was
  written before there were three.
- **Do not** cover everything in spikes, use rust as the only colour, or copy the
  vehicles, signs or lettering of a film or a miniature game.

### Fortress cities

- **[Direction]** An industrial civilisation under siege: walls, layered cities,
  working infrastructure, serial industrial and military machines. Robust,
  practical, readable. Blue, grey and cream, amber signals. Order, discipline,
  defence of positions; ballistic and defensive.
- **[Proposed] Shape.** Symmetrical, boxy, chamfered. Large plain faces with one
  cut or step. Few parts, each with a clear edge. The same hatch, lamp and
  handle on every machine: they come from the same factory.
- **[Proposed] Construction.** Panels on a grid, lifting points, service hatches,
  numbers. Joints under a collar or a boot.
- **[Proposed] Movement.** Starts and stops cleanly, one axis at a time. A turret
  comes to rest, then fires; this is for the eye and adds no delay to the game.
- **[Proposed] Detail level.** Fewer small parts than the Scavengers and more
  plain surface.
- **Do not** use the lettering of a real force, or the police and patrol marks of
  an existing series; do not let amber go beyond edges and lamps.

### Martians

- **[Direction]** Humans, not monsters. Machines that take after an animal
  (beetle, spider, mantis, centipede) and stay mechanical. Segmented armour,
  ivory and black ceramic, covered joints, violet sensors and light, warm
  copper. Fluid, precise, predatory; energy, pulses, drones, control. Clean,
  modular, geometric outposts that contrast with the ground they stand on.
- **[Proposed] Shape.** One closed curve from front to back, cut into
  overlapping segments, narrow at the joints. Weight held low, the tool carried
  in front like a claw or a sting. Symmetrical along the body.
- **[Proposed] Construction.** Ivory shell outside, black structure under it,
  copper only where something turns or carries current. No bolts in sight. The
  shell opens, and the violet light comes from there.
- **[Proposed] Movement.** Continuous: parts ease in and out together, the body
  stays level while the limbs work. It goes still before it strikes.
- **[Proposed] Detail level.** The lines between segments are the detail. No
  small loose parts.
- **Do not** use flesh, slime, teeth, eyes with a pupil or insect hair; do not
  make it hover; do not use magenta, which is close to the red of enemy shots.

### Each faction on wheels, tracks and limbs

**[Direction]** All nine combinations exist. **[Proposed]** How to tell them
apart:

| | Wheels | Tracks | Limbs |
| --- | --- | --- | --- |
| Scavengers | Unequal wheels, open arches, chains or spikes | Bare track, rollers in sight, taken from a digger | Legs from booms and pistons, uneven stance; a tank head on four legs is one example |
| Fortress cities | Equal wheels in a row, full arches | Track under a straight skirt | Two or four thick legs, square feet, booted joints |
| Martians | Wheels half inside a shell, one hub light; six wheels with pincers is one example | Narrow track under a curved, segmented hood | Thin at the joint, broad at the shell, in even numbers |

### Emblems

**[Proposed]** Three original marks, each a different kind of drawing, so that
the kind is recognised before the sign. The final drawings come after the
approval and are checked against existing trademarks and series.

| Faction | Drawing | Idea | Where |
| --- | --- | --- | --- |
| Scavengers | Brush stroke, off-centre, never twice the same | A hook that catches a broken ring | Side, over whatever was there |
| Fortress cities | Stencil, squared, with a number | Three merlons over a line | Roof and both sides, same place on every machine |
| Martians | Inlay between two segments, on the axis | Three nested wedges that point forward | Middle of the back |

Diagonal warning stripes appear on the boards of all three factions and in the
logo. They mean "danger, moving part" and identify nobody.

## Colour

The hues are **[Direction]**; the values are **[Proposed]**. They live in
`projects/scrap-arena/art/bible/palette.json`, one per material slot of the
models. They are the colour of the clean material, before light, wear and dirt.

| Slot | Share | Scavengers | Fortress cities | Martians |
| --- | --- | --- | --- | --- |
| `paint` | most of the body | ochre `#cf9432` | blue `#4a68a5` | ivory `#ece3d2` |
| `panel` | the second colour | red primer `#a8402b` | grey `#8f979f` | black `#25252b` |
| `steel` | structure | warm iron `#554f4b` | cold iron `#565b62` | dark `#34323a` |
| `accent` | edges, one or two places | stolen grey-green `#7d8a86` | amber `#e5ab43` | copper `#b5653a` |
| `marking` | emblem, numbers | chalk `#d8c6a4` | cream `#e7d6b8` | deep violet `#5a2a82` |
| `lamp` | lights | warm white `#ffd58a` | amber `#ffb52e` | violet `#a855ff` |

`track`, `rubber`, `glass` and the cut face of a broken cube stay common to all.

### The player's greys

**[Approved]** by the owner in astra's chat, 2026-12-31: the player's machine is
grey, in several shades, with no emblem, and a recovered module keeps the colours
of its faction. The shades are **[Proposed]**:

| Slot | Shade |
| --- | --- |
| `paint` | light grey `#a8abad` |
| `panel` | middle grey `#777a7c` |
| `steel` | dark grey `#4a4d50` |
| `accent` | palest grey, on edges only `#c6c9ca` |
| `marking` | `#8f9294`, for seams and hatches: there is no emblem |
| `lamp` | cold white `#f2f4f5` |

- **Checked at 10 m**, since the camera stays close to the player. The three
  main shades stay apart from each other, and the light one from the paint of
  every faction and from the asphalt.
- **Not for an enemy.** At 54 m no grey stays clear of all three factions at
  once, so no other machine is mostly grey.
- These results are for the cel light. In realistic light the grey comes close to
  the Scavengers' ochre everywhere, for who does not see red and green well: see
  [the next check](#in-realistic-light).

### What the check says

#### In the Godot game

Run `python projects/scrap-arena/art/bible/check_palette.py`. Its arithmetic
reproduces five colours of a capture of the game to within one step in 255. It
compares flat colours only: it does not replace looking at the game. Distances
between colours are in OKLab, times 100.

- **The three `paint` colours stay apart** at 10, 25 and 54 m (the distance of
  the first wave), in all three bands, for normal vision and for the two
  red-green deficiencies. The lowest value is 8.7, in shadow at 54 m, Scavengers
  against fortress. The floor of 8 is a proposal, not calibrated with players.
- **The first choice failed.** With red primer as the Scavengers' main colour and
  a blue close to the boards' navy, that pair fell to 4.8. This is why the ochre
  leads and why the blue is lighter than on the boards.
- **Small areas do collide.** Ochre against fortress amber, red primer against
  Martian copper, the irons against each other. The second colour, the accent
  and the iron never identify a faction alone.
- **White and grey turn mauve in the shade.** The purple shadow draws today's
  pale vehicle as `#736171`, and would draw the ivory as `#997b8e`. It
  is the look of that game: ivory is recognised there by its lit side, by the black
  beside it and by the violet light.
- **The amber is close to a warning.** Fortress amber and the orange of a tank's
  warning are 7.6 apart. The next table gives the rule.

#### In realistic light

Run `python projects/scrap-arena/art/bible/check_places.py`. Its lights are my
estimates for six places, not measures, and it knows nothing of shape: it finds weak
pairs and approves nothing.

- **By day, in clear air or under cloud, the three paints hold** at 10, 25 and 54 m.
  The lowest value is 8.2, Scavengers against fortress at 54 m.
- **With a low sun and on Mars by day** ochre fails against blue and against ivory
  at 54 m, and is at the limit against blue at 25 m on Mars.
- **In mist and at a Martian sunset colour is not enough.** In the misty woods ochre
  and blue fail even at 10 m. There the faction is told by shape, lamps and dark
  parts, or not at all.
- **The player's light grey is too close to ochre in every place**, 7.8 at best, in
  the worst case of the three kinds of sight, and in mist or at a Martian sunset to all
  three paints. The grey is approved and stays. What
  sets the player apart is the clean, unmarked body and the camera behind it; an
  enemy of the Scavengers needs its dark and red parts in view.
- **Wear eats the faction.** By day an ivory shell with 30% of rust, or a blue one
  with 35% of pale dust, falls under the floor.

### Colours the game already uses

They tell the player what to do and come before any faction. **[Proposed]** No
faction uses them on a large or a blinking surface.

| Meaning | Where it is set, under `projects/scrap-arena/game/` |
| --- | --- |
| Enemy shot, red | `scripts/arena.gd`, `scripts/enemies/enemy_type.gd` |
| Tank about to fire, orange | `data/enemies/*.tres`, drawn by `scripts/enemies/telegraph_view.gd` |
| Salvage, green for a module and yellow for scrap | `scripts/workshop/salvage_marker.gd` |
| Can and cannot be mounted, green and red | `scripts/workshop/workshop.gd` |

So fortress lamps are small and steady, never flashing. A Martian weapon glows
violet on the machine, and its shot keeps the colour of every enemy shot.

## Surfaces

**[Proposed]** What each material looks like. The values are those of the models the
owner accepted for the trailer (#273), except the rows with a star, added with
mira-artist and not used yet. They are a starting point, not a limit; the fortress
cities have no accepted model yet.

| Material | Metal | Roughness, 0 mirror to 1 chalk | What makes it believable |
| --- | --- | --- | --- |
| Painted plate | no | .52 to .58 | Chips to primer or iron at edges and handles; rubbed smoother where hands and boots pass |
| Structural iron | half | .46 | Dark, oily near joints, dusty on top |
| Bare rusty iron * | half where rubbed, no under rust | .75 | Plates that were never painted: brown in the hollows, dark iron where they are touched |
| Painted signs, pale paint, the bone of a skull * | no | .60 | Dull ivory, lightly worn, never shiny |
| Tracks | half | .50 | Bright only where they meet the ground and the wheels |
| Rubber | no | .82 | Dusty, paler on the worn edge |
| Hoses, canvas * | no | .60 | Dull and soft, dusty on top; never the gloss of glass |
| Glass | no | .08 | Dark, with the sky in it |
| Lens of a lamp * | no | .10 | Clear glass over a cup that shines by itself; off, it is the darkest spot around |
| The rod of a ram | full | .16 | The only mirror on a machine |
| Martian ivory | no | .62 | Ceramic: an even sheen, sharp chips, hairline cracks, no scratches of bare metal |
| Martian structure | a third | .48 | Black with a hint of brown, no dust inside the joints |

- **Wear has a cause.** Chips on edges, scratches along the way things move, soot
  around an exhaust, drips under a bolt, rust where water stays. The middle of a
  plate is the cleanest part.
- **Never uniform.** A machine has one or two worn places and calm surfaces between.
- **Gloss varies inside one material.** An even value is what makes it look like
  plastic.
- **The condition follows the finish**, [below](#finish-l1-l2-l3), not the faction.
- **Size gives the scale.** Bolts, scratches, weld beads and grain keep their real
  size on a small and on a large machine, so the texture has the same density
  everywhere. In the game only marks of a few centimetres read at 10 m; finer ones
  are for renders and close views, and in the game they would flicker (silas).

## Finish: L1, L2, L3

**[Approved]** The finish shows the quality of a module: L1 scrap, L2 clean
industrial, L3 painted (`projects/scrap-arena/README.md`,
`module-quality-tiers.md`).

The finishes rendered so far also change the hue. L1 is orange rust on every
machine, which is now a Scavenger colour, and L3 is green on some vehicles and
blue-grey, ochre, cream or red on others. **[Proposed]** The finish changes
condition, precision and trim, inside the hues of the faction:

| | L1 | L2 | L3 |
| --- | --- | --- | --- |
| Everyone | Worn, a part missing or replaced | Whole, plain | Cared for, full livery and emblem |
| Scavengers | Rust, bare weld, part of it unpainted | Primer and ochre, patched | Painted by hand, trophies, one stolen part shown off |
| Fortress cities | Faded blue, dents, a plate with another number | Factory paint, stencil | Cream band, amber edges, unit number |
| Martians | Shell cracked or missing, black structure in sight, **no rust** | Whole shell, plain ivory | Copper lines, inlay, brighter violet |

In the game today a module's level changes numbers and nothing that is seen: the
finishes exist only in the Blender previews.

## Damage

**In the game today** a module is intact, working, damaged or destroyed by the
cubes it has left; broken cubes disappear and show the cut face; a dead machine
turns to soot. No faction changes those rules or thresholds.

**[Proposed]** The same state, told by three materials:

| | What breaks off | What is under it | Smoke and light |
| --- | --- | --- | --- |
| Scavengers | Whole plates, chains, bolts | More rust, frame | Black smoke, open flame |
| Fortress cities | Square chunks of plate | Grey primer, ordered ribs | Grey smoke, the amber lamp goes out |
| Martians | Curved shards | Black ribs, copper | Little smoke, violet flickers, then dark |

A wreck is the same soot for all: once dead, whose it was matters less than that
it is dead.

## Building a machine

- **[Direction]** Mounting stays on the 0.5 m grid, and locomotion is replaced
  only with the same type, in its slots.
- **[Direction]** Hierarchy: chassis, then mount points, then turret, arm,
  locomotion and equipment, then secondary modules. **[Proposed]** Detail and
  contrast follow it: a secondary module is never the brightest or busiest part.
- **[Proposed]** Every faction is made of cubes. It is one of the partner's
  suggestions in `projects/scrap-arena/direction.md` (2026-12-31), not a condition
  set by the owner.
- **[Proposed]** For the Martians the cubes stay underneath: the curve is in the
  skin, and a broken shell shows the cubes.
- **Contract.** `m2-bases-layout.md` for ports, anchors and cubes. Art changes
  the skin, never a cube, a port, a pivot or a collider.
- **[Proposed]** A mount point looks the same on every faction, so that the
  player learns it once.
- **Scale.** One unit is one metre. The vehicle of the game is the yardstick: its
  size and those of the bases are in
  `projects/scrap-arena/evidence/variants-readability.md`. **[Proposed]** Doors,
  hatches, ladders and railings keep human size in every faction: all three are
  people.

## Reading it from the game's cameras

At 1080 pixels of height and the game's 70 degree field of view, a metre covers
771 / distance pixels: 77 at 10 m, 31 at 25 m, 14 at 54 m. **[Proposed]** tests:

| Distance | What must be told | Test |
| --- | --- | --- |
| 54 m | Machine or not, facing, faction | Black silhouette, then a capture without colour, then with it |
| 25 m | Role, locomotion, main weapon | Capture in the game |
| 10 m | Finish, damage, emblem, mounts | Capture in the game |
| From above | Facing, faction, where the weapon points | Top view |

- **[Proposed] From above** the roof carries the identity: the main colour covers
  most of it, the front differs from the back in shape and not only in colour,
  and the emblem or number is on it. The view of the overworld is not decided
  yet; this rule holds for any high camera.
- **[Proposed] The front view counts most**, since an enemy that attacks shows
  its front. It is also the weakest one measured so far: at 54 m, R03 and T05 are
  told apart from the front only by their size.
- **[Proposed] Two kinds of machine never differ only in tint.** Today the
  player's tank, the siege tank and its leader are one shape in three tints.

### Without outlines and flat colours

Outlines and flat colour made a machine easy to read for free. Realistic light does
not: it adds highlights, shade, dirt and haze. **[Proposed]** What must do the work:

- **Light against dark comes first.** In a capture without colour, body, structure
  and tool are three clear steps. Each palette has a light or middle body on a dark
  structure: keep the dark parts dark.
- **Calm surfaces.** At least half of each side is plain. Small parts stay together,
  around the tool and the joints.
- **Edges catch the light.** Every plate has a pale edge at least 3 cm wide, two
  pixels at 10 m, and a dark gap of some centimetres from the next one. It is the
  outline, made by the shape. In a render it is a real chamfer; in the game it can be
  in the texture (normal map), which costs fewer triangles. This is for the next
  models: the approved ones have thinner edges, and change only if the owner says so.
- **Large faces are never glossy.** Under about .45 of roughness the sky covers the
  colour. Bare metal has no colour of its own: it never identifies anyone.
- **Wear, dust and rust cover at most a quarter of the main colour**, and never the
  roof or the front at once. It is a little under the 30% at which the estimate above
  fails by day; with a low sun much less is enough, so there shape has to do the work.
- **A machine keeps off its ground:** the ground is darker and duller, and the shadow
  where it stands is always there.
- **Signals do not share the light of the scene.** Warning, shot and salvage shine by
  themselves, have a shape of their own and are tested in full sun, where a glow is
  weakest. Nothing else on a machine is as bright.
- **Damage is told by shape before darkness.** Soot looks like shade: a hole, a bent
  plate or a missing part comes first, then the pale broken face, then the soot.
- **Where colour fails, something else is added:** in mist, at sunset and far away,
  the lamps of the faction, in their own pattern.

It passes when the table above is answered on captures in sun, in shade and in haze,
by people who were not told the answer.

## Effects

The rules below are **[Proposed]**. Budgets are silas's (#219); sounds and
effects are teo-audio-vfx's. The physics, the damage and the timing do not
change: only what is seen and heard on top of them.

The look of imaginary modules, light effects included, has its own supplement:
[modules and effects](art-bible-modules-and-effects.md).

| | Scavengers | Fortress cities | Martians |
| --- | --- | --- | --- |
| Muzzle | Dirty, uneven flash, thick smoke | Short square flash, side vents | Violet gathers inward, then a thin pulse |
| Hit given | Sparks, bent metal, flying bits | Dust, a clean hole | A ring that closes, a brief glow at the edge |
| Movement | Exhaust, dripping, dust | Even dust, brake lamps | Almost none, a light that runs along the body |
| Warning, beside the game's own | Engine revs, the tool lifts | Lamp holds, turret stops | Goes still, the shell opens |
| Shape | Splinters | Blocks and straight lines | Arcs and thin rings |

An effect lasts as long as what it tells. None hides the target it hits, and
none is told by colour alone.

**[Proposed]** Without the cel shading, from teo-audio-vfx's reading of the Godot
effects (#404). Those stay as they are; this is for the look that follows.

| | How it looks | Take care |
| --- | --- | --- |
| Fire | Brightest in the middle, with a soft, broken edge that turns to soot | The pale core is still the first thing seen |
| Smoke and dust | Uneven puffs with soft edges, lit by the sun and the sky of the place | See-through layers that overlap cost the most: few large puffs, measured before they are adopted. Smoke thins before the next shot |
| Chips and shards | The gloss and the broken face of the material they come from | Small ones vanish on a textured ground: movement and dust carry them |
| Fragments of a machine | Torn plate and pale fracture, like a cut cube | |
| Sparks, enemy warnings, markers | As today: they shine by themselves | A thin streak fades on a bright ground: to be checked in full sun |

How bright fire and sparks are was set for the light of the Godot game, so it is set
again for the new one.

### Sound

Heavy, physical sound, metal without a bell's ring: the approved direction is in
`projects/scrap-arena/audio/README.md`. **[Proposed]** The hit stays common, and
a faction adds one layer on top.

- **Scavengers:** loose metal, an engine that misses, chains, a horn.
- **Fortress cities:** relays, hydraulics, even motors, one alarm tone.
- **Martians:** a low hum that rises, clicks in quick order, silence before the
  strike. No voice and no creature.

## Environments

The three families are **[Direction]**; the rest is **[Proposed]**.

**[Direction]** The places are on Earth or on Mars, and they vary: the desert is one
of them, not the rule (the owner on Discord, 2027-01-01, #385).

| | Shapes | Ground and materials | Light and haze |
| --- | --- | --- | --- |
| Fortress cities | Layers: wall, road, workshop, houses above. Straight lines, large numbers | Concrete, blue-grey steel, cream plaster | Cool shade, amber windows, thin smoke |
| The wild lands: ruins and motorways | Broken human grid, one large leaning thing per view | Asphalt, rust, dust | A low sun; in the Godot game, its desert sunset |
| The wild lands: woods, marshes, mountains | The same ruins, taken back by the ground | Dark green, wet brown, bare rock | Green-grey, cold white or low mist |
| Martian outposts | Few smooth volumes on legs, set down and not built; repeated modules | Ivory, black, the ground left untouched | Local violet, long shadows |

**[Proposed]** The same places by planet. On Mars nothing grows in the open and no
water runs:

| | Earth | Mars |
| --- | --- | --- |
| Places | Motorway, industrial ruins, woods, marsh, mountain, snow, port | Canyon, dust plain, field of stones, polar ice |
| Who feels at home | Scavengers and fortress cities | Martians |
| Ground | Asphalt, mud, leaves, snow | Rust, dark basalt, pale dust, ice |
| Light and haze | By the place, in the table above | Dusty butter-yellow by day; at sunset the sky goes **blue around the sun** ([NASA][mars-sunset]), the reverse of ours |
| Weather | Rain, mist, snow | Dust: a wall far away, then thin haze |

- **One sign for each planet.** The player should know which it is in one look:
  something that grows, or something built by people long ago, on Earth; the colour
  of the sky and bare layered rock on Mars.
- **The wall of a canyon can serve both**: light, sky and ground make it one or the
  other.
- **The ground can swallow a faction.** A first trial with today's light and two
  flat grounds, worst case, floor 8. On ice `#cfd8dc` the Martian ivory is lost at
  every distance (under 4). On red ground `#8f4a30` the Scavengers' red primer
  disappears, and their ochre and the fortress blue hold at 10 and 25 m but not at
  54 m. There the machine needs a dark edge, its own dust or a darker ground under
  it. Worked out with `drawn` and `apart` of `check_palette.py`, so for the cel
  light: to be done again for the realistic one.
- **The ground stays darker and duller than the machines**, wherever it is.
- **Before a new light is used**, its sun, shade and haze go into `check_places.py`:
  haze is what moves the results most.
- **The district of today** is the first of the wild lands: ruins of a human
  industry. It belongs to nobody and stays as it is.
- The Italian working title "Terre di Mezzo" is close to the Italian name of
  Tolkien's Middle-earth. It should not reach the public.

[mars-sunset]: https://science.nasa.gov/resource/sunset-in-mars-gale-crater/

## A short storyboard

**[Proposed]** Text only: it fixes order, distance and meaning, not frames. It is
short, and made with the game's engine.

1. **Wide, dusk.** A motorway crosses the ruins of an industrial district. Far
   away, the wall of a fortress city with a few amber lamps.
2. **Low, from the side.** A Scavenger convoy passes close: unequal wheels,
   chains, a hook painted over an old sign. Noise fills the shot.
3. **From above.** The convoy stops. A blue column of three equal machines holds
   the junction, turrets already pointed.
4. **Close.** A Scavenger's jaw opens. A fortress lamp stays lit. Neither moves.
5. **Wide, sudden quiet.** On the ridge behind both, a curved shape that seemed
   part of the landscape stands up. Violet runs along its back.
6. **Close.** A thin pulse, no smoke. A blue plate falls and shows the ribs.
7. **Behind the player's machine**, in the game's own camera: grey, patched, one
   module of each faction. It drives in.

## The visual benchmark

The issue asks for a small playable one. **[Approved]** by the owner in astra's
chat, 2026-12-31, as described here and as an issue of its own. It is not built
yet, and it was thought for the Godot game and its cel light. **[Proposed]** It waits for
the freeze of #399, and then runs in the new look. Content, with models that exist and no new one:

- the present district, unchanged, reached through a development option;
- the vehicle, the tank and R03, each in the three palettes, so that shape and
  colour are judged separately;
- the vehicle in the player's greys, alone and with modules in the colours of
  each faction;
- the three in a row at 10, 25 and 54 m, in sun and in shade, and from above;
- for the Martians, colour only, on borrowed shapes: this was approved before the
  manta existed.

The colours could be applied when the game loads a model, by the name of the
material slot: `_material_like` in `game/scripts/robots/module_view.gd` already
reads each colour there. No model file would change, and without the option the
game would look as it does today. ilan-gameplay-programmer and silas should
confirm this before it is planned; I have read the code and not tried it.

It passes if quinn-qa and pip-playtester, who are not told the faction, answer
the table under
[Reading it from the game's cameras](#reading-it-from-the-games-cameras) from its
captures, and if silas measures no cost beyond the difference between two equal
runs.

## What the graphics card allows

The laptop with the GTX 1650 Ti is one of the two reference machines. The limits
are silas's to set in #219 and are not set yet; the laptop's baseline for it is
still to be measured. Until then this document gives no figure, only an order of
preference, **[Proposed]**:

1. Identity comes from shape and main colour, which add no cost of their own.
2. One main material for the opaque surfaces of all factions: the difference is
   parameters, not a new shader. Glass and lamps are variants of their own.
3. Few textures, shared: one set of scratches, grain and dirt for all machines, and
   one small sheet for liveries and emblems.
4. Light on a machine is a bright colour with the glow of the game, not a new light
   with shadows.
5. No faction gets its own full-screen pass or stacked transparent layers. The passes
   common to the whole game are decided by the measures of #219.
6. A Martian shell stays inside the same triangle budget as every base
   (`TRIANGLE_BUDGET` in `projects/scrap-arena/art/shared/verify_base.py`, a trial
   figure). Wheels and tracks are the first place to save.
7. Every new vehicle is designed with a plain version for distance in mind.

What the realistic look costs on that laptop is **not measured**. The preset describes
renders made offline, and a game gives up part of it. **[Proposed]** order, reviewed by
silas on paper:

- **First to go:** reflections of the scene, bounced light worked out live, soft
  shadows.
- **Last to go:** the shadow under a machine, the light edges, the difference of gloss
  between materials, and with it the reflection of the sky and the light that fills the
  shade. Without something to reflect, metal turns black and gloss cannot be seen.

## Originality

- References set a mood and never a shape. No vehicle, emblem, uniform, lettering
  or name of an existing work.
- Someone else's reference is linked, never committed.
- Generated pictures are explorations. Garbled letters or marks in them are not
  copied to a model.
- Before a name or an emblem is public, it is searched for among trademarks.

## When a thing is approved

**[Proposed]**

| Step | Who judges | Passes if |
| --- | --- | --- |
| Sketch | Owner | Faction told from the black silhouette, front and side |
| Model | astra for this document, quinn-qa for the checks | `verify_base.py` passes; the table of distances holds; the main colour of each material is the palette's |
| In the game | quinn-qa, pip-playtester | Captures at the three distances, in sun and shade; the reserved colours still clear |
| Cost | silas | Inside the budget of #219, once there is one |
| Look | **Owner** | The owner says so, on that model |

A look the owner has already approved stays approved until the owner changes it.
Every change is a new version beside the old one.

## What does not agree yet

Found while writing. Each has a proposal above or a decision below.

- **Finish and faction use the same colours.** L1 is Scavenger orange on every
  machine; the L3 of the roller tank is close to fortress blue; that of the
  spiked coupe is close to Martian ivory.
- **Rank uses hue too.** The siege tank is tinted cream and the leader red.
- **The player has the look of a faction.** The first vehicle is pale with amber
  edges: with this direction it reads as fortress. Settled by the player's greys,
  not carried out yet.
- **`detail-target.md` asks every base for spikes and scrap.** It fits one
  faction of the three.
- **`direction.md` has the third faction based in space**, and suggests floating
  parts. The owner's private direction (**[Direction]**) gives it outposts on the
  ground, and nothing hovers. That file is vera-partner's, so it is not changed here.
- **Board 03 is lit in magenta and shows a craft in the air.** The written
  direction says violet, and wheels, tracks or limbs. This document follows the
  writing. Drones are equipment, and are designed in #258.
- **The pictures picked in #209** on the same day differ: a white and yellow
  fortress, a smooth black and white Martian.
- **One model is labelled Martian in the [art audit](art-audit.md), the manta**, on
  wheels, which came after this was written. The other vehicles queued as issues come from sketches made before this
  direction.

- **Other documents still ask for cel shading.** `machine-variants.md`,
  `detail-target.md`, `projects/scrap-arena/README.md` and the wiki belong to others
  or describe the Godot game. The trailer's prompts (#272) say "ink outlines and flat
  shading": the owner was asked on 2027-01-01 whether the trailer changes too, and
  said yes (#273). **The trailer is suspended since 2027-01-02** (#271, as relayed).

## Decisions for the owner

| # | Question | Recommendation |
| --- | --- | --- |
| 1 | What does the player's machine look like? | **Decided, 2026-12-31:** grey in several shades and unmarked, while recovered modules keep their faction's colours |
| 2 | Does the finish stop changing hue? | Yes, by the table above |
| 3 | May each place have its own light and haze? | Yes: without cel shading there is no common light left to keep |
| 4 | Which rules if a pick of #209 and the approved boards disagree? | The boards for identity; the picks of #209 for proportions and drawing |
| 5 | How are the siege tank and its leader told from the player's tank? | By shape: another base for the enemy when one enters the game. The tints stay until then |
| 6 | R07 and M04: Scavengers or fortress? | Scavengers, as they were approved |
| 7 | What replaces "Terre di Mezzo"? | "Terre aperte", in English "the Outlands", after a search |
| 8 | Is the visual benchmark built as described? | **Decided, 2026-12-31:** yes, as an issue of its own |
| 9 | What is modelled next? | One Martian machine before more Scavenger ones |
| 10 | Does cel shading come back, on the vehicles only? | **Left open by the owner:** "Forse lo useremo sui mezzi, ma per ora niente". When it is taken up: the same machine in the same realistic place, drawn both ways, before choosing. The risk is a machine that looks pasted on its ground |

The issue's first two points asked for three directions to choose from. The owner
has since approved one direction with three factions, and this document covers
that one. Whether those points count as met is the owner's to say.
