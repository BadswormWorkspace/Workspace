# Scrap Arena: the Art Bible

Issue #215, astra, 2026-12-31. **Status: proposed.** The owner approved the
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

**[Approved]** on 2026-12-26 (`projects/scrap-arena/README.md`), the "wasteland"
look of `projects/scrap-arena/game/scripts/levels/look.gd`: flat colour in three hard
bands of light, dark brown outlines, purple shadows, haze that grows with
distance, flat wear.

**[Proposed]** Read "wasteland" as a way of drawing, not as a place. The bands,
the outlines and the flat wear stay the same everywhere. The colour of the sun,
the shadow, the sky and the haze belong to the place: see
[Environments](#environments). Today the game has one set of them, a desert
sunset.

Consequences for whoever makes an asset:

- **Shape first, then colour, then detail.** A detail that no outline or band
  shows at 10 m is not worth its triangles.
- **No photographic texture.** Colour is flat, one per material slot. Wear is
  flat patches with a hard edge.
- **Light is not a material.** Do not paint highlights or shadows into a colour.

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
models, and `check_palette.py` beside it draws them through the game's own bands
and haze.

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
- The purple shadow warms these greys towards mauve, as it does today's vehicle.

### What the check says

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
  pale vehicle as `#736171`, and would draw the ivory as `#997b8e`. It is the
  approved look; it means that ivory is recognised by its lit side, by the black
  beside it and by the violet light. The visual benchmark has to show whether
  that is enough.
- **The amber is close to a warning.** Fortress amber and the orange of a tank's
  warning are 7.6 apart. The next table gives the rule.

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
  set by the owner; the cel shading, under
  [How it is drawn](#how-it-is-drawn), is the owner's.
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
| 54 m | Machine or not, facing, faction | Black silhouette, then flat colour |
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
| The wild lands: ruins and motorways | Broken human grid, one large leaning thing per view | Asphalt, rust, dust | Today's sunset |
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
  it, and the palette check must run with the real colours first. Worked out with
  `drawn` and `apart` of `check_palette.py`.
- **The ground stays darker and duller than the machines**, wherever it is.
- **Before a new light is used**, the palette check runs again with its sun,
  shadow and haze: a green-grey haze will move the results.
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
yet. Content, with models that exist and no new one:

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

1. Identity comes from shape and flat colour, which add no cost of their own.
2. One shader for all factions: the difference is parameters, not a new shader.
3. No texture for a livery. An emblem is geometry or one small shared sheet.
4. Light on a machine is a bright colour with the glow the game already has, not
   a new light with shadows.
5. No new full-screen pass and no stacked transparent layers for a faction.
6. A Martian shell stays inside the same triangle budget as every base
   (`TRIANGLE_BUDGET` in `projects/scrap-arena/art/shared/verify_base.py`, a trial
   figure). Wheels and tracks are the first place to save.
7. Every new vehicle is designed with a plain version for distance in mind.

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
| Model | astra for this document, quinn-qa for the checks | `verify_base.py` passes; the table of distances holds; only palette colours |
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

## Decisions for the owner

| # | Question | Recommendation |
| --- | --- | --- |
| 1 | What does the player's machine look like? | **Decided, 2026-12-31:** grey in several shades and unmarked, while recovered modules keep their faction's colours |
| 2 | Does the finish stop changing hue? | Yes, by the table above |
| 3 | May each place have its own light and haze? | Yes, keeping the bands, the outlines and the flat wear |
| 4 | Which rules if a pick of #209 and the approved boards disagree? | The boards for identity; the picks of #209 for proportions and drawing |
| 5 | How are the siege tank and its leader told from the player's tank? | By shape: another base for the enemy when one enters the game. The tints stay until then |
| 6 | R07 and M04: Scavengers or fortress? | Scavengers, as they were approved |
| 7 | What replaces "Terre di Mezzo"? | "Terre aperte", in English "the Outlands", after a search |
| 8 | Is the visual benchmark built as described? | **Decided, 2026-12-31:** yes, as an issue of its own |
| 9 | What is modelled next? | One Martian machine before more Scavenger ones |

The issue's first two points asked for three directions to choose from. The owner
has since approved one direction with three factions, and this document covers
that one. Whether those points count as met is the owner's to say.
