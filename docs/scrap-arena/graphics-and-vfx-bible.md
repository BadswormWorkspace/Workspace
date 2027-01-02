# Scrap Arena: the Graphics & VFX Bible

Issue #215, astra, 2027-01-02, asked for in astra's chat the same day, in the owner's name: a review on paper, joined
to the [Art Bible](art-bible.md). **A proposal, not approved;** what the owner did approve is under
[the plan](#the-plan). It starts nothing: no render, no editor, no
measure, no change to a model, and it does not hold the demo (#545).

With contributions written the same day by silas (cost), teo (effects), mira (materials and models), lena
(screen and settings), pip (trials) and vera (direction).

**Looks only.** An imaginary game. Modules, effects and bodywork are decoration here: no rule, no damage
value, no design or test of a real weapon.

## In short

1. **This page is an index with the missing pieces.** What the Art Bible and its companions already say
   stays there; [the map](#the-map) says where. New here: graphics presets, body variants, one answer for
   each contradiction, how a look is judged, and the plan.
2. **Light first.** In the first pictures from Unreal the sun was not where it was meant to be, and the sides
   the player looks at were almost black. The correction is in #551, not seen yet. No material can be judged
   before it.
3. **The laptop gives up the light that bounces, not the meaning.** Epic asks for a stronger card than the
   GTX 1650 Ti for Lumen, Unreal's live bounced light. So every look must work without it.
4. **The PC adds matter, never information.** What the player must understand is the same on both cards.
5. **A rule becomes approved only when the owner has seen it in Unreal** and said yes to it: the owner's answer
   of 2027-01-02, as vera reports it in #558, not merged yet.
6. **The first demo is judged on the RTX 4070 alone:** High, 1920 x 1080, 60 frames a second. The laptop comes
   after it.
7. **The long list of techniques is in [the catalogue](graphics-and-vfx-matrix.md),** corrected against the code. It
   is not a list of work.

## How to read the status

| Status | Meaning |
| --- | --- |
| **Owner** | The owner decided it; the source records the words |
| **Accepted picture** | The owner said yes to one picture. It approves that look, not the rule behind it |
| **Proposed** | Written by the studio. Everything on this page, unless marked |
| **Seen in Unreal** | It was in a picture or a play of the Unreal scene. Seen is not approved |

Path of a rule (the owner's answer as reported in #558, not merged yet): *proposed*, then *seen in Unreal*,
then *approved* by the owner's yes to what they saw.

**Engine: Unreal 5.8, and no other.** The version in use is 5.8.4. Two files at `76e065d1` say so: the laboratory's
inventory, `projects/scrap-arena/evidence/unreal-lab/inventory.md`, and the demo's script,
`projects/scrap-arena/unreal-lab/run.ps1`, which stops with any other version. The owner's words, and how they
arrived, are in the [direction](../../projects/scrap-arena/direction.md) and in #554. What has to be measured in Unreal
before a rule of the older pages counts is under [to be measured in Unreal](#to-be-measured-in-unreal).

**Since then** the owner adopted Unreal 5.9 as the engine («Sì, adotta 5.9 come motore», 2027-01-02). The project on this
branch is still at 5.8.4, and the table below describes it; the move to 5.9 is in #587, a draft.

## The project today

Read from the code of the first scene, at `76e065d1` (#552, which holds #548 and #551). Nothing was opened or run.
**Written in the code does not mean seen:** #551 and #552 are compiled and were never played.

| | What is there | What this Bible asks that is not there |
| --- | --- | --- |
| Engine | Unreal 5.8.4 (`run.ps1`), DirectX 12, Shader Model 6, the engine's default way of drawing (Deferred) | |
| Bounced light and reflections | Lumen for both, by the project's settings | a version without it, for the laptop |
| Shadows | virtual shadow maps, one sun | a cheaper kind to compare; cost never read |
| Light | one sun, a computed sky, a sky light that follows it; the sun is now behind the player's left shoulder | |
| Exposure | **automatic**, lowered a little | fixed, set on the player's grey |
| Haze | none; the ground goes on to the horizon | a little, far away only |
| Materials | the engine's plain material with a colour for each slot name | metal and roughness by name |
| Real shapes | vehicle, tank and cannon with `-Shapes`, **one object drawn for each cube**, no plain version for distance, no texture coordinates, no bones | fewer objects, or a plain version: the first suspect for the cost |
| Effects | flash with a short light; dust on the ground, at the landing and at the break; sparks and bits of steel. Plain solid shapes | sparks that shine; soft dust on High; a mark on the machine that is hit |
| Movement | wheels turn and lift, the turret follows the aim | recoil and settling of the body |
| HUD | words and bars with a dark ground, a mark over the fallen turret | a mark at the edge when the turret is out of view (lena) |
| Presets and options | none | High first; then the others, and the player's options |
| Switches | `-Shapes` only | one for each change |

**What follows from it:** the shapes, the sun and the first effects are written. The nearest gaps, all small on
paper, are fixed exposure, metal and roughness by name, and switches.

## The map

| Subject | Where the rule lives | Status today |
| --- | --- | --- |
| World, factions, three locomotions | [Art Bible](art-bible.md#the-factions) | Owner for the direction; details proposed |
| Realistic materials and light, no cel shading | [Art Bible](art-bible.md#how-it-is-drawn), [render guide](art-bible-renders.md) | Owner, as a look |
| Faction colours | [Art Bible](art-bible.md#colour), `projects/scrap-arena/art/bible/palette.json` | Hues: Owner. Values: proposed |
| The player's greys | [Art Bible](art-bible.md#the-players-greys) | Grey, no emblem: Owner. Shades: proposed |
| Metal and roughness of each surface | [Art Bible](art-bible.md#surfaces) | Proposed |
| Materials of the vehicle and the tank in Unreal | [the two machines' materials](unreal-first-scene-materials.md) | Proposed; colours coded in #551, not seen yet |
| Finish of a module, L1 to L3 | [Art Bible](art-bible.md#finish-l1-l2-l3) | Three levels: Owner. Keeping the hue: proposed |
| Places, light and haze | [Art Bible](art-bible.md#environments) | Three families, Earth and Mars: Owner. The rest: proposed |
| Look of modules and light effects | [supplement](art-bible-modules-and-effects.md) | Boards and movement: accepted pictures. Rules: proposed |
| A stopped part, a warning | [its page](stopped-part-and-warning-look.md) | Proposed |
| Effects of the first scene, by event | [the scene](unreal-first-scene.md#what-is-heard-and-seen-by-event) | Proposed; partly coded in #551 and #552, never played |
| Cinematic action, mass, camera shake, sound | [audiovisual direction](audiovisual-direction.md) | Direction: Owner, as relayed. How: proposed |
| Words and marks on the screen | [HUD](unreal-first-scene-hud.md), [states and contrast](unreal-first-scene-hud-states.md) | Proposed |
| Restyle of the two machines | [restyle](certified-machines-restyle.md) | Variant A of both: accepted picture; not built |
| Frame time and what to cut | [first scene's budget](unreal-first-scene-budget.md), [budgets](quality-and-budgets.md) | One limit proposed for the scene; no graphics budget yet (#219) |
| Where a model or a sound comes from | [provenance](asset-provenance.md) | See the page |

## Visual direction

**Believable matter on bold shapes.** The surface and the light are realistic; the outline is exaggerated
enough to be told at a glance.

The screen answers the player in this order. When two things compete, the higher one wins (vera's order):

| | The player asks | What answers first | Then |
| --- | --- | --- | --- |
| 1 | Did I hit? | the mark where the shot lands | its sound |
| 2 | What changed? | the missing cubes, the part that comes off | dust at the break |
| 3 | What can I collect? | the part itself, lying apart | its mark and name |
| 4 | What threatens me? | the warning line | the enemy's shape and colour |
| 5 | How is my machine? | its own missing parts | the HUD |
| 6 | How heavy, how fast? | recoil, settling, dust at the wheels | sound |

One exception: **a warning is never covered by anything above it.** It is fourth in attention and first in
protection.

## Readability

The tests by distance are in the [Art Bible](art-bible.md#reading-it-from-the-games-cameras). Added here:

- **Light against dark before colour.** Every picture that is judged is also looked at in grey and blurred.
- **Ground darker and duller than the machines.** Seen in Unreal: bright ground lines were stronger than the
  machines.
- **Two machines that fight never share a main colour.** Seen in Unreal: the vehicle and the tank, both pale
  with orange trim, looked like one team.
- **The grey and the ochre are a known weak pair** in realistic light. The player is also told apart by the
  clean body, the enemy by its dark and red parts.
- **The HUD is drawn after the scene,** so exposure, glow and haze do not touch it. Text has a ground of its
  own, at least 72% black, and is never under 16 px at 900 lines. A mark without a ground has a pale fill, a
  dark rim and its own shape (lena).
- **Marks that point at something in the world are drawn on the screen,** so dust does not fade them (lena).
- **The middle of the screen belongs to the aim:** no words in the central 40% (lena).

## Materials and light

### Materials

Two steps (mira). The second starts only if the first is not enough.

| Step | What | Needs |
| --- | --- | --- |
| 1 | One colour, one metal value, one roughness for each slot name | Nothing new: the names arrive in Unreal |
| 2 | Wear with a cause: mud low down, soot at the exhaust, gloss that varies | Computed from the place inside the part, since the files have no texture coordinates. Never tried, cost unknown |

- **The aim is the locomotive's picture** the owner accepted on 2027-01-02 (#380). It is a look: its
  materials are Blender's and do not travel to Unreal.
- **Metal needs something to reflect.** The sky reflection stays on every preset, or iron turns black.
- **No light painted into a colour,** and no material left on its default.

**Material system: Substrate** (#598). The owner, 2027-01-02 20:04:52, relayed by the coordinator: «No, adottiamo il
nuovo senza confronto», about Substrate. It is the standard material system of Scrap Arena on Unreal 5.9, with no A/B
comparison. The two steps above and the demo's frame-time target stay.

- **Not done yet:** the project setting is not written, and what the engine does today for this project was not
  verified. Nothing was opened or run.
- **Later, in a window with the owner's yes:** a simple graphics smoke test on neutral materials and scenes, and the
  frame time against the demo's target.
- **[Car Paint Material](https://www.fab.com/listings/9d9a51f1-aad3-4289-8e09-dc87ee56caa1)** (Stone Material, CC-BY 4.0,
  credit required) is kept apart in the asset store and is not imported before the setting is ready
  ([receipt on #385](https://github.com/BadswormWorkspace/Workspace/issues/385#issuecomment-8314526171)).

### Light

1. **One sun, behind the player's shoulder in the first scene,** so that what the player looks at is lit.
2. **Fixed exposure, set on the player's vehicle:** its light grey stays grey, never white. Unreal does it with the
   manual mode, or with the same lowest and highest brightness ([page][exposure]).
3. **The shade is dark and still readable.** No large area is pure black or pure white.
4. **The shadow under a machine is always there,** on every preset.
5. **Lamps are bright colours, not new lights with shadows.**
6. **The look is set without live bounced light first,** then with it. If a scene needs Lumen to be read, the
   scene is wrong.

Point 6 comes from a fact. Epic's page on [Lumen][lumen] asks for a GTX 1070 or better for its lighter path
and an RTX 2000 or better for the full one. The GTX 1650 Ti is under both. At the Low level Lumen is off and
only a sky light without shadows is left ([performance guide][lumen-perf]).
Both were read in their 5.8 version **by an assistant for astra, who did not open them.** The same holds for every
page of Epic cited here.

## Atmosphere

One light and one haze for each place, from the [Art Bible](art-bible.md#environments). The rule that was
missing is **how much haze is allowed**:

- Haze passes only if, in grey, at 10, 25 and 54 m, one still finds the machine and the warning line (teo).
- It starts **behind** the fight. Near the player the air is clear.
- It covers the edge of the world. Seen in Unreal: a black band where the ground ended.
- Dense smoke, weather and volumetric fog wait: see [what waits](#what-waits).

| Place | Mood in one line | First to be built |
| --- | --- | --- |
| The open lands, "Badlands" | dark ground, thin dust, ruins far away | Yes: the first scene. Grey morning or full sun is [for the owner](#decisions-for-the-owner) |
| Fortress cities | cool shade, amber windows, straight lines | Later |
| Martian outposts | few smooth volumes, violet in dark recesses | Later |

## The three factions

"Badlands" is, in the documents, a place, and its faction is the Scavengers. The owner's request uses it for
the faction. The working names stay until the owner says so.

| | Scavengers (Badlands) | Fortress cities | Martians |
| --- | --- | --- | --- |
| Main and second colour | ochre, red primer | blue, grey | ivory, black |
| Small touches | grey-green, chalk | amber, cream | copper, violet |
| Main matter | painted sheet over warm iron | thick, even paint over cold iron | ceramic over a dark structure |
| How it shines | small bright edges where worn | dull, even sheen | a narrow highlight along the curve |
| How it ages | chips to primer, local rust | fades, dents, a replaced plate | hairline cracks, chips, **no rust** |
| Light of its own | sparks, heat that cools | cold white for effects, amber for lamps | violet in a dark slit |
| Motion | late, shakes, settles | one axis at a time, stops clean | continuous, all together |
| The risk | hot orange reads as "about to fire" | amber reads as the player's shot | ivory is lost on ice and pale dust |
| Machine to start from | the tank, seen in Unreal but not yet in ochre; R03 as a file | **none accepted** | the manta, as a file |

The colour codes live only in `palette.json`. This page does not copy them, so that they cannot drift apart.

**Review.** The palettes hold by day in clear air and fail with a low sun and in mist: there shape and lamps
must do the work. This is an estimate made without Unreal, to be done again on captures.

## Base models and body variants

### A variant is not a quality level

Three things change how a machine looks, and the player must not mix them up:

| | Says | Changes | Must not change |
| --- | --- | --- | --- |
| **Base model** | what it is, whose it is | shape, proportions | |
| **Finish** L1 to L3 | how good the module is | condition, precision, trim | hue |
| **Body variant** | taste only | where the faction's colours go, pattern, mark | condition, outline, anything that says something |

So **a variant moves the colours around and adds no wear**: wear already means quality and damage.

### Rules for a variant

- It is a **copy**. The original and its certification stay (mira).
- It never touches cubes, mount points, pivots, muzzles, wheels or what can be hit.
- It keeps the faction's hues and at least half of its main colour. It never uses the colours reserved for
  shots, warnings and salvage.
- It never looks like a part to collect, a stopped part, or a place where a module can be mounted.
- It costs nothing in a fight: no new light, no new transparent layer, the same main material.
- The player's variants stay in the greys, unmarked, until the owner says otherwise.

### First proposals, on paper

| Machine | Base | Variant 1 | Variant 2 |
| --- | --- | --- | --- |
| Player's vehicle | the greys, variant A of the restyle | darker grey on bonnet and rear box | one pale band across the roof |
| Scavenger machine | ochre with red parts | doors and plates of different ochres | a hand-painted stripe, chalk |
| Fortress machine | blue with grey | grey with blue panels, cream number | cream roof band |
| Martian machine | ivory with black | black segments alternate with ivory | copper line along the back |

Each is a set of values by slot name; what needs a drawn pattern or a mark waits for texture coordinates or a
computed mask. Relative cost (silas, not measured): colours small, added parts medium, new shells large.

**Check:** from behind, at the distance of the game's camera, beside an ochre machine, base and variant side by
side. It passes if the faction and the finish are still named right.

### How the base vehicle shows wear and blows

Asked by the owner in vera's chat on 2027-01-02. **Four looks with no rule behind them,** on a neutral, invented,
civil vehicle without modules. They are not variants, not quality levels and not the game's damage.

| Look | What is seen | Where |
| --- | --- | --- |
| **Intact** | clean panels, even gloss, thin dark gaps between them | everywhere |
| **Marked** | paint rubbed or chipped to primer, dust, shallow scratches | every panel |
| **Bent** | the same panel with a soft fold and one lifted edge, drawn for its look | a few large panels only |
| **Missing** | the panel is gone; under it a simple dark inner shape that keeps the outline | every panel |

- The outline stays the same in all four: the vehicle is always recognised.
- **The grid of cubes is never seen.** Loose bits are decoration, gone in about a second.
- No real breakage is studied or copied, and no look says where a vehicle is weak.
- "Marked and missing on every panel, bent on a few" is vera's advice, not approved.
- They are prepared shapes that are swapped. A mesh that changes shape comes only if that is not enough, and then
  it cannot be a [Nanite][nanite] mesh.
- First as still pictures of the same vehicle from the same camera, in M3, with a yes of their own. No picture
  before the owner agrees.
- **The neutral vehicle does not exist yet:** it is a new, simple model to be made first, not estimated (mira).
- The player's vehicle and the tank come after that yes: on the vehicle the chassis and the cabin, on the tank the
  hull, the front plate and the engine deck. Turrets, modules, wheels and tracks get materials only (mira).

## Effects

### The contract (teo)

- **An effect changes no rule:** it stops nothing, hurts nothing, pushes nothing, can be collected by nobody.
- **Nothing is told by an effect alone.** With every particle off, the shape of the machine, the HUD and the
  sound still say it.
- **Every effect has an event, an end, and goes away on a restart.**
- **Effects go up and away from the point hit.** What starts from the player's own action frees the aim within
  0.3 s.
- **Smoke that lasts means one thing:** a part that has stopped.
- Loose bits are far smaller than a cube, do not glow and are gone in about a second.
- No more than three flashes a second over a large area, and never a full white or red screen.

### Which effects, and what each card draws

Times are first values, not tried. In order of protection: the last rows go first.

| Effect | It says | At most | On the GTX 1650 Ti | The RTX 4070 adds |
| --- | --- | --- | --- | --- |
| Warning before an attack | where and when | as long as the warning | **the same** | nothing |
| Signs of a stopped part | do not fear it, do not count on it | while it is stopped | hanging piece, dark lamp, one puff at a time | soft puffs lit by the place |
| Mark of a hit | I hit, and what happened | 1 s | a flat shape | a trace that fades |
| Part that comes off and lands | what fell, and where | 1 s | few large grains | more grains, bits of steel |
| Flash of the player's shot | I fired | 0.1 s | the shape | its short light |
| Sparks and loose bits | weight, nothing new | 0.7 s | off | on |
| Dust at the wheels | I am moving | 0.5 s | off | on |

**Order** (teo). For the demo: the turret comes off, the turret lands, the flash of the shot, the shot on the
ground (drafts #551 and #552, never played). The mark of the hit on the tank is missing: it is added only if at the
first trial people do not understand that they hit. After the demo: the stopped part, the warning, the trace that
fades, dust at the wheels. Unreal's particle system, if chosen, starts there; the demo keeps its plain shapes.

**What goes first if frames are missing:** dust at the wheels, then sparks and loose bits, then the light of the
flash, then the number of grains.

## Presets and the two machines

**Nothing in this table was run or measured** (silas). The starting point, on paper:

| | Low | Medium | High | Ultra |
| --- | --- | --- | --- | --- |
| Sun shadow | short, hard | longer | soft | soft, longest |
| Indirect light | sky | sky | sky | live |
| Reflections | sky | sky | on screen | on screen or live |
| Dark in the creases | contact only | cheap | on | full |
| Fog | plain | plain | plain | volumetric |
| Smoke and transparency | fewest | few | more | most |
| Clean edges | FXAA | temporal, to compare | temporal | temporal |
| Picture scale | under 100% | under 100% | 100% | 100% |
| Plain versions of far things | nearest | near | far | farthest |

- **A preset changes nothing that can be hit, seen or collected.** A plain version never stands where a shot can
  reach.
- **Never off:** the warning, the mark of a hit, the signs of a stopped part, the shadow under a machine, the
  reflection of the sky.
- Unreal keeps separate levels for shadows, effects, textures and the rest ([list][scal]), so a preset is a choice
  for each of them and not one switch.
- The names follow the studio's, not Unreal's. Unreal calls its top level Epic and aims it at 30 frames a second
  on consoles ([guide][lumen-perf]): **Ultra promises no speed.** Unreal's own levels turn Lumen on earlier than
  this table; ours are to be set by hand.

### The target of the first demo

The owner's, as relayed in #555: **RTX 4070, High, 1920 x 1080, 60 frames a second, 95 frames in 100 within
16.7 ms,** with memory and video memory really measured, also because the game may have to run with less memory.
The laptop, at Low and Medium, comes after the demo and is no condition for it.

### The limits proposed for each preset

Only the High frame time is the owner's. **Everything else is a first proposal of the prepared roadmap, never
measured;** the owner decides after the readings.

| | Low, GTX 1650 Ti (4 GB) | Medium | High, RTX 4070 (12 GB) | Ultra, RTX 4070 |
| --- | --- | --- | --- | --- |
| Picture | 1600 x 900, drawn at 67 to 80% | 900 or 1080 lines, 80 to 100% | **1920 x 1080** | 2560 x 1440, drawn smaller |
| 95 frames in 100 within | 33.3 ms; 16.7 to be tried | 16.7 ms on the PC; 33.3 on the laptop | **16.7 ms** | no promise |
| Video memory, the game | 2.5 to 2.7 GB | as Low on the laptop, 6 GB on the PC | 7.5 GB | 9 GB |
| Video memory, whole card | 3.3 GB | as Low on the laptop, 8 GB on the PC | 9.5 GB | 10.5 GB |
| Lumen, virtual shadow maps, Nanite | must work without | without | each only after its own reading | as High, and more |

### What was measured

Window 5 of the Unreal trial ([#471](https://github.com/BadswormWorkspace/Workspace/pull/471), a draft): RTX 4070,
packaged Development build, **1600 x 900**, not waiting for the screen, plain boxes without final materials, dust or
sound.

| Scene, runs that count | 95 in 100 within | Within 16.7 ms | The scene itself |
| --- | --- | --- | --- |
| A building that falls | 6.74, 9.45 and 11.33 ms | 99.90 to 99.98% | **not right:** it does not fall as it should |
| 16 vehicles | 8.19, 8.29 and 8.47 ms | 99.89 to 99.94% | **does not pass:** one vehicle went too far away |

- The frame times are good; **it is not a pass for the trial,** and it says nothing of High at 1920 x 1080, which
  has 44% more pixels and, with this preset, was never run.
- The game's own memory was seen at about 3.6 GB in two runs watched for it. Video memory has no reading there.
- To compare two looks use the vehicles: their equal runs differ by 0.3 ms. The building's differ by 4.6 ms, so
  it can only say pass or fail (silas).

| | RTX 4070 | GTX 1650 Ti, after the demo |
| --- | --- | --- |
| Starts on | High | Low |
| Worth spending on | soft shadows, smoke lit by the place, more bits at the break | the shadow under machines, clean edges, the sky in the metal |
| First to go | reflections on the screen | smoke that says nothing, then the picture scale |
| Not promised | Ultra at 60 frames a second | any frame rate: **it was never measured in Unreal** |

**What the player can set** (lena): window or full screen, resolution, vertical sync and frame limit; the
preset; camera shake down to zero; fewer flashes; HUD size and the darkness behind the words. Motion blur is off
at the start. Few options, and none removes what tells the state of the game.

## Contradictions found, and one answer for each

If the owner accepts this page, the older page is corrected, in a change of its own.

| The documents say | Proposed answer |
| --- | --- |
| The Art Bible has open flames and smoke on a damaged Scavenger; the page of the stopped part has no flame | No flame on a stopped part. Fire is for what burns or is dead |
| The Art Bible has thick smoke when a Scavenger fires and moves; the supplement keeps lasting smoke for stopped parts | One short puff on firing, none while moving |
| Warnings "as today", or dashed and then unbroken | Dashed, then unbroken, with a dark rim |
| Soft puffs, or flat solid shapes first | Both: flat shapes on Low, soft puffs from High |
| The supplement allows no new light; for Unreal nothing is written | One short light for a flash, without shadows, off on Low |
| Effects are described by faction; the player's cannon has none | A module keeps the effect of whoever made it; the line is the player's colour |
| Martian ceramic .62 in the Art Bible, .35 to .55 in the render guide | The render guide: it is what the owner accepted. To be seen in Unreal |
| The tank is grey in variant A and ochre in the first scene | Both stand: grey is the player's tank, ochre an enemy of the Scavengers |
| Each stopped block smokes, or two threads at most on a machine | Open: nora's |

### To be measured in Unreal

None of these rules counts before its reading.

| Rule | What to measure |
| --- | --- |
| The faction colours stay apart at 10, 25 and 54 m | captures of the same machine in each palette (#281) |
| Which palettes fail with a low sun, in mist, on Mars | captures in the light of the place, when it exists |
| The lights of effects keep clear of the signals | captures in full sun first |
| The reading distances and the sizes in pixels | sizes with the camera of the first scene, at 1920 x 1080 |
| The brightness of fire, sparks and lamps | the same captures, once light and exposure are fixed |
| Frame time and memory (#219) | the series described [below](#the-comparison-demo) |

## How a look is approved

| Step | Who | Passes if |
| --- | --- | --- |
| 1. On paper | astra | It is in the map, contradicts nothing, and says what it replaces |
| 2. Same machine, same look | mira or silas, never the maker | One object in every view; nothing floats or crosses |
| 3. In the game | pip, quinn | The [comparison](#the-comparison-demo) below |
| 4. Cost | silas | On High, inside the target of the first demo; where there is no limit, written down |
| 5. Yes | **The owner** | They saw it in Unreal. Only now the rule is approved |

**Coherence, five questions with a yes or a no:**

- [ ] Is the faction named right, from the grey picture?
- [ ] Do two things with the same meaning look the same everywhere?
- [ ] Is every mark, light and smoke there for a reason that can be said?
- [ ] Is the meaning the same on Low and on High?
- [ ] Does it use only colours of its faction, and none of the reserved ones?

## The comparison demo

The first scene, with **one switch for each change** (pip). Not a new level.

- **Switches, all off at the start:** shapes, materials, light, haze, flash, dust, bits at the break, body
  variant, preset. `-Shapes` exists in #551; the others do not.
- **A pair differs by one switch.** One more pair at the end: all off against all on.
- **Pictures are taken by the script,** at events and not by hand: start, shot, landing, turret off, turret
  landed, collected, end; and the tank at 50, 25 and 15 m.
- **First the same thing twice.** A difference no bigger than that one proves nothing.
- **Video:** the same script at one written frame rate. The way to record is still to be chosen.
- **Speed apart from pictures** (silas). Packaged build, High, 1920 x 1080 read from the run itself, not waiting for
  the screen, quiet machine, one run to warm up and three that count.
- **Written for each run:** half and 95 in 100, the slowest; time of the processor and of the card, apart; the game's
  memory; video memory of the whole card, before and at its peak. Today's log lacks the game's memory and the two
  separate times: they have to be added first (dante).
- **The worst moment is in it:** the shot, the turret off and its landing, with the effects on (teo).
- **A difference counts** only if it is larger than what two equal runs differ by. More than 5% or half a
  millisecond beyond that is said aloud and never accepted by itself.
- **With each result:** commit, switches, preset, resolution. Without them it is not evidence.
- **Who looks does not know which is which,** and the maker does not judge. How many pictures and what counts as
  a pass are written before looking: the trial of #380 stopped because the eye missed small differences.
- **The question is «Cosa è successo?»,** with nothing named. The change helps only if the event is in the answer.

## The plan

**The roadmap is approved for P0 and P1,** with the PC as the first measure, as relayed in #555. P2 and P3 are not
authorised. **The approval starts nothing by itself:** each opening of Unreal, each picture, each removal and each merge
still needs its own yes, and the demo in progress comes first.

**Epic: the look and the effects of Scrap Arena, in Unreal.** One, under #215. No issue is opened from this page.

| Stage | Passes when (gate) | Issues that exist | Proposed hands |
| --- | --- | --- | --- |
| **M0. One engine, assets safe** (P0) | the plan of #554 is followed, each step with its yes; models, sounds and numbers the demo reads have a new home first | #399, #432, #433, #554 | otto, vera, quinn |
| **M1. The demo in progress** (P0) | a person who was told nothing says what happened; the HUD reads in every capture | #545, #485, #495, drafts #548, #551, #552 | dante, ilan, teo, lena, quinn |
| **M2. First readings on the PC** (P0) | the first scene, effects on, is read at High and 1920 x 1080 with memory and video memory; two equal runs are known | #219, the method of #471 | silas, dante, quinn |
| **M3. One pilot machine** (P0 and P1) | fixed exposure, metal and roughness by name pass the three distances, in grey too; then the owner says yes to still pictures of the neutral shell and its four looks; the three factions are told apart | #215, #281, #216, #517 | astra, mira, silas, teo, lena |
| **M4. The Graphics Lab** (P1) | one change at a time, same thing twice first; real captures | #281, the scene of #545 | rex, lena, teo, silas, quinn |
| *M5. Finer quality, M6. Experiments* (P2, P3) | *not authorised* | | |

**Order and dependencies**

- M1, then M2, then M3, then M4: this is the critical path. **The laptop is not on it.** Its first reading comes
  after the demo and holds nobody.
- M0 runs beside them and **must not break M1**: the demo takes its models, some sounds and the game's numbers from
  folders that the clean-up will touch.
- Inside M3: light and the least materials first, then the shell (decision 2, answered as relayed). A body judged in
  the wrong light is judged twice.
- The stills of the shell need a window for Blender, not for Unreal. What is painted in Blender does not travel:
  in Unreal it is made again from values.
- **Substrate** (#598): the setting comes before any import of a new material, and its smoke test needs its own window.

**Proposed corrections to the prepared roadmap**

| It says | Proposed | Why |
| --- | --- | --- |
| Readings on both PCs in M2 | the PC only; the laptop after the demo | the owner's later correction (#555) |
| The switches come with the Lab, in M4 | flash, dust and bits get theirs in M2 | without them M2 cannot say what the effects cost (teo) |
| 16 vehicles as a good reading | good frame times in a scene that does not pass | the report of #471 says so |
| The building and the vehicles as one range of results | compare with the vehicles only | equal runs of the building differ too much |
| Changing meshes for the shell | prepared shapes, swapped | simpler, and it leaves Nanite free |
| Reflections captured and on the screen from Medium | the sky's reflection first, the rest after a reading | fewer things to pay before knowing the cost |
| Limits for memory and the laptop's 30 frames a second | kept as proposals | nothing was measured |

The corrections to single rows are in [the catalogue](graphics-and-vfx-matrix.md#the-corrections-and-why).

### What waits

Damage that differs by faction, laser and energy effects, dense smoke, weather, large collapses, cinematic
scenes, Mars, emblems, step 2 of the materials, running tracks and walking legs. The four looks
of the base vehicle come with M3.

## Decisions for the owner

vera takes them to the owner, one at a time, when they are needed.

| # | Question | Where it stands |
| --- | --- | --- |
| 1 | Is a rule approved only after you see it in Unreal? | Answered yes, as vera reports it in #558, not merged yet. It approves no rule by itself; the page stays a proposal, rule by rule |
| 2 | Light and materials before bodywork? | Answered on 2027-01-02, as relayed in astra's chat: «Sì, luce/materiali prima». First a reference for light and materials, then the variants of the neutral base |
| 3 | May a body variant add parts, or only change colours and materials? | **Open.** Advice: only colours and materials at first |
| 4 | Do the player's variants stay grey and unmarked? | As decided on 2026-12-31 |
| 5 | Is "Badlands" the new name of the Scavengers, or only the place? | Not asked yet; only the place, until then |
| 6 | Is the first scene a grey morning or full sun? | **Open.** To be chosen on two captures, not on paper |
| 7 | May the laptop be used for a first reading? | Answered: after the demo (#555) |
| 8 | Is the blind trial of the faction colours (#281) made in Unreal? | **Open.** Advice: yes, with the same questions, in M3 |
| 9 | Substrate: compare it with the current materials first? | Answered on 2027-01-02, as relayed by the coordinator: «No, adottiamo il nuovo senza confronto» (#598) |

## Not known

- The costs in the catalogue and the limits of the presets, but for High's frame time: nobody measured them.
- How any of this looks or what it costs in Unreal: the presets, the times and the variants were never tried.
- Whether Unreal on the laptop refuses Lumen or runs it badly. The page gives a minimum and not what happens
  under it.
- How much two equal runs of the first scene differ.
- What virtual shadow maps cost with so many separate objects. Epic's page on them could not be read.

[lumen]: https://dev.epicgames.com/documentation/en-us/unreal-engine/lumen-technical-details-in-unreal-engine?application_version=5.8
[lumen-perf]: https://dev.epicgames.com/documentation/en-us/unreal-engine/lumen-performance-guide-for-unreal-engine?application_version=5.8
[scal]: https://dev.epicgames.com/documentation/en-us/unreal-engine/scalability-reference-for-unreal-engine?application_version=5.8
[exposure]: https://dev.epicgames.com/documentation/en-us/unreal-engine/auto-exposure-in-unreal-engine?application_version=5.8
[nanite]: https://dev.epicgames.com/documentation/en-us/unreal-engine/nanite-virtualized-geometry-in-unreal-engine?application_version=5.8
