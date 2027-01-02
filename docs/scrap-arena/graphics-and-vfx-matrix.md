# Scrap Arena: the catalogue of graphics and effects

Issue #215, astra, 2027-01-02. Companion of the [Graphics & VFX Bible](graphics-and-vfx-bible.md). It is the long
list prepared for the owner, for Unreal 5.8.4 (the version the demo's script asks for), turned into English and
checked against the scene's code at `76e065d1`. Nothing was opened, run or measured.

**A catalogue, not a list of work.** No row becomes a task by itself. The owner approved the roadmap for P0 and P1,
as relayed in #555; no row was approved one by one, and **P2 and P3 are not authorised**.

**Looks only.** Every row on fights, breaking and wear is a picture in an imaginary game: no rule, no damage
value, no real device, nothing real to test.

## How to read a row

| Column | Values |
| --- | --- |
| **#** | its place in the list, always the same |
| **Today** | **Written**: in the scene's code. **Part**: a first or partial version. **Set**: a setting says so. **Default**: the engine does it unless told otherwise; the project says nothing. **Paper**: an idea written down. **?**: not verified; many effects of the engine's camera are on by default, and nobody has looked. **Out**: left out. None of them means *seen* |
| **In Unreal** | built in, add-on (to be checked and licensed), made outside (Blender), made by us, none |
| **Priority** | P0 comes before everything else, P1 is for the first version, P2 after a reading, P3 optional. It is the priority inside this list: **it does not change the demo in progress**, also called P0 (#545) |
| **Effort** | L, M, H |
| **Cost** | processor / card / video memory. L, M, H, or ↘ where a saving is expected. **Guesses by comparison, never measured** |

`a → **b**` is a correction proposed by astra: first the prepared list, then the proposal. Rows that say "same as"
are one piece of work with the row they name.

## The corrections, and why

| Rows | Change | Reason |
| --- | --- | --- |
| 61, 64, 66, 114, 118 | not verified → part | `ScrapShow.cpp` has a flash, dust, sparks and bits of steel, as plain solid shapes. Compiled, never played |
| 98, 207, 210, 205, 274 | not verified → written or part | The sky scatters light (`ScrapGameMode.cpp`); wheels turn and lift and the turret follows the aim (`ScrapVehicle.cpp`); a mark stands over the fallen turret (`ScrapHud.cpp`) |
| 160, 217 | written → part | Plain cubes are drawn as copies; **with the real shapes each cube is an object of its own** (`ScrapModels.cpp`). It is the first suspect for the cost |
| 163, 164 | not verified → part | The machines' build scripts already soften the edges |
| 136, 150, 245 | set or not verified → default | The project's settings do not name them; for 245, [Epic's page][tsr] says the engine turns its method on |
| 48 | P1 → P0 | Exposure is automatic today and must be fixed before any look is judged |
| 247 | P1 → P0 | The owner's render preset begins with "Photorealistic" and the cel shading is gone. 247 is the surface, 248 the shape: both count |
| 20, 35, 155 to 158, 219 to 221 | P0 → P1 | The machines have no texture coordinates and no textures. The first step is one colour, one metal value and one roughness by name, and needs none of these |
| 55, 59, 63, 227 | P0 → P1 | The demo keeps its plain shapes; Unreal's particle system starts with M3, if chosen (teo) |
| 65 | P0 → P1 | Lasting smoke means a stopped part, which is not in the demo |
| 76, 89, 202, 203 | P0 → P1 | The four looks start as prepared shapes that are swapped. Changing a mesh comes only if that is not enough, and Nanite does not support it ([page][nanite], read by an assistant) |
| 82, 83 | P0 → P2 | Tied to real collisions and to saved games they would be rules; the four looks have no rule behind them |
| 13, 224, 235 | P0 → P1 | They serve the laptop, which comes after the first demo |
| 39, 40 | P0 → P1 | Faction colours are judged first without a filter, or the filter hides the fault |
| 142, 144 | P0 → P1 | The sky's reflection is already there; captures come after a reading |
| 69, 70, 117, 121, 131, 133, 182 | P1 or P2 → P3 | No card in the game asks for them. They would be new features |
| 72, 74, 85, 124 | P1 → P2 | The game has its own way of falling; large collapses and big fires wait |
| 192 to 195, 197, 199 to 201, 206, 209 | P1 → P2 | The machines are solid shapes without bones. Walking legs and running tracks wait |
| 265 | P1 → P2 | Nothing in the first version needs it: the HUD's rule already puts words and marks on the screen |
| 181 | P2 → P3 | Seeing through things tells the player more: a rule, not a look |
| 126 | P2 → out | No look needs it |

**Epic's 5.8 pages were read by an assistant for astra, who did not open them.** As reported: 134 has no Lumen,
Nanite or virtual shadow maps ([list][paths]); 236 works only there, and 238 is not among the methods named
([page][aa]). Not found on those pages: 16, 17 and 135.

[tsr]: https://dev.epicgames.com/documentation/unreal-engine/temporal-super-resolution-in-unreal-engine?application_version=5.8
[nanite]: https://dev.epicgames.com/documentation/en-us/unreal-engine/nanite-virtualized-geometry-in-unreal-engine?application_version=5.8
[paths]: https://dev.epicgames.com/documentation/unreal-engine/supported-features-by-rendering-path-for-desktop-with-unreal-engine?application_version=5.8
[aa]: https://dev.epicgames.com/documentation/unreal-engine/anti-aliasing-and-upscaling-in-unreal-engine?application_version=5.8

## The catalogue

### Light

Waits for M2: readings, materials, a fixed scene. Proposed: silas, astra.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Global Illumination | Set | built in | P1 | H | M/H/H | Light that bounces; on Low a still sky and captures | A/B of a room in shade and in light, no flicker |
| 2 | Dynamic Lighting | Written | built in | P0 | M | L/M/L | Moving lights; few, and with a short reach | Scene in sun and against the light, frame time |
| 3 | Baked Lighting | ? | built in | P2 | M | L/L/M | Light computed beforehand for scenery that never changes; not together with Lumen | A/B, still; no light left where nothing shines |
| 4 | Volumetric Lighting | ? | built in | P2 | M | L/H/M | Light that spreads in the air; plain fog on Low | A beam in a fixed scene, card time |
| 5 | God Rays | ? | built in | P2 | M | L/M/L | Decorative rays; a flat picture on Low | They read without covering an outline |
| 6 | Light Probes | ? | built in | P2 | M | L/L/M | Samples of the computed light; a plain ambient instead | A moving prop shows no jump |
| 7 | Emissive Lighting | ? | built in | P1 | M | L/M/L | A surface that shines; its colour is not the light it gives | The material reads without Lumen too |
| 8 | Indirect Lighting | Set | built in | P1 | H | L/H/M | Reflected light; the sky instead | A/B of a hollow: not black; cost |
| 9 | Ambient Lighting | Written | built in | P0 | L | L/L/L | The general light, captured from the sky | Three fixed hours, the palette holds |

### Shadows

Waits for M2: readings, distances, light. Proposed: silas.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 10 | Dynamic Shadows | Set | built in | P0 | M | M/H/M | Shadows of what moves; cascaded maps instead | No shadow jumps, frame time |
| 11 | Contact Shadows | ? | built in | P1 | M | L/M/L | Contact at short range; creases computed beforehand instead | Wheel on ground reads, A/B |
| 12 | Soft Shadows | ? | built in | P1 | M | L/H/M | Soft edges; the basic filter instead | Steady edge, no noise |
| 13 | CSM | ? | built in | P0 → **P1** | M | M/M/M | Far shadows on Low; virtual shadow maps are the High choice | 10, 25 and 54 m, no jumps |
| 14 | PCF | ? | built in | P2 | L | L/M/L | The shadow's built-in filter, not a switch of its own | Edges and steadiness compared |
| 15 | SSAO | ? | built in | P1 | M | L/M/L | Darkness in the creases, on the screen; computed beforehand instead | Hollows read better, never darkened twice |
| 16 | HBAO | ? | none | P3 | H | L/H/M | A kind of crease shadow nobody asked for; use 15 | The engine is not changed; the reason is written |
| 17 | GTAO | ? | built in | P2 | M | L/M/L | A finer crease shadow; use 15 | A/B of look and cost; not required |

### Materials and textures

Waits for M3: a master material, licences. Proposed: mira, astra, silas.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 18 | PBR | Part | built in | P0 | M | L/M/M | Materials that answer to light as real ones; a light master | Turntable under three lights, not plastic |
| 19 | Albedo | Part | built in | P0 | L | L/L/M | Base colour with no light painted in | Palette kept, no painted light |
| 20 | Normal Map | ? | built in | P0 → **P1** | M | L/M/M | Small relief; baked | Right direction, no seams |
| 21 | Roughness Map | ? | built in | P0 | L | L/L/M | How wide the shine is; one value for each name first, a map later | Metal and paint under one sky |
| 22 | Metallic Map | ? | built in | P0 | L | L/L/M | Metal or not; one value for each name first, a map later | Metal and non-metal told apart |
| 23 | Height Map | ? | built in | P2 | M | L/M/M | Relief by height; a baked normal map instead | No distortion at a low angle |
| 24 | Displacement Map | ? | built in | P3 | H | M/H/H | Real relief, drawn only; mesh or normal map on Low | One trial; collisions untouched |
| 25 | Ambient Occlusion Map | ? | built in | P1 | L | L/L/M | Baked hollows; not added to 15 | Contact areas not blackened |
| 26 | Emissive Map | ? | built in | P1 | L | L/L/M | Shining parts; a flat tint instead | Reads with the glow off |
| 27 | Specular Map | ? | built in | P2 | L | L/L/M | Shine of what is not metal; the default is fine | Controlled comparison |
| 28 | Opacity Map | ? | built in | P1 | M | L/M/M | Cut-outs and transparency; cut-outs preferred | Overdraw, no sorting flicker |
| 29 | Bump Mapping | ? | made by us | P2 | M | L/M/L | Small relief from a height; a baked normal map instead | Same look at a distance |
| 30 | Clear Coat | ? | built in | P2 | M | L/M/L | A second glossy coat; plain roughness instead | Not plastic; High only |
| 31 | Subsurface Scattering | ? | built in | P3 | H | L/H/M | Light inside a translucent matter; opaque instead | Only if an asset needs it |
| 32 | Anisotropic Shading | ? | built in | P2 | M | L/M/M | Shine with a direction; roughness instead | Turntable of a brushed material |
| 33 | Parallax Occlusion Mapping | ? | built in | P3 | H | L/H/M | Apparent depth; a normal map instead | A/B close up |
| 34 | Triplanar Mapping | ? | built in | P1 | M | L/M/M | A texture laid by axis, without coordinates; hand-made coordinates on Low | No seam on a prop |
| 35 | Texture Blending | ? | built in | P0 → **P1** | M | L/M/M | Layers of matter and wear; a simple atlas instead | Two coherent materials, shader cost |

### After the picture is drawn

Waits for M2: a fixed camera, colours set. Proposed: astra, silas; lena for comfort.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 36 | Bloom | ? | built in | P1 | L | L/M/L | Glow around bright things; moderate | Reads without dazzling |
| 37 | HDR | ? | built in | P1 | M | L/M/M | Wide range of light; the normal screen is the base | Both kinds of screen, apart |
| 38 | Tone Mapping | ? | built in | P0 | L | L/L/L | How bright light fits the screen; fixed | No burnt white, no closed black |
| 39 | Color Grading | ? | built in | P0 → **P1** | M | L/L/L | Colour mood of the whole picture; the same for all factions | A/B of the palette in fixed light |
| 40 | Color Correction | ? | built in | P0 → **P1** | L | L/L/L | Exposure and colour set right; same tool as 39 | Grey card is neutral |
| 41 | LUT | ? | built in | P2 | L | L/L/L | A table of colours; the parameters of 39 instead | A/B |
| 42 | Motion Blur | Set off | built in | P3 | L | L/M/M | Blur of what moves; off in play | Nothing is lost; a switch |
| 43 | Depth of Field | ? | built in | P2 | M | L/M/M | Blur out of focus, garage and photos; off in play | Menu and garage |
| 44 | Lens Flare | ? | built in | P3 | L | L/M/L | Lens reflections; leave out | Does not touch the HUD |
| 45 | Chromatic Aberration | ? | built in | P3 | L | L/L/L | Colour fringes; off | Comfort, sharp text |
| 46 | Film Grain | ? | built in | P3 | L | L/L/L | Film noise; off | No noise far away |
| 47 | Vignette | ? | built in | P2 | L | L/L/L | Dark corners; off as an option | The edges are seen |
| 48 | Auto Exposure | Part | built in | P1 → **P0** | M | L/L/M | Exposure that follows the light; fixed for the first demo | No pumping out of a shade |
| 49 | Eye Adaptation | Part | built in | P1 | L | L/L/M | Same thing as 48 | As 48 |
| 50 | Sharpening | ? | built in | P1 | L | L/L/L | Sharper picture; off if it makes halos | A/B of text and outlines |
| 51 | Screen Distortion | ? | made by us | P2 | M | L/M/M | Waves over the picture; a flat picture instead | Covers neither view nor HUD |
| 52 | Heat Haze | ? | made by us | P2 | M | L/M/L | Trembling air, local; a flat picture on Low | Clean edge, by distance |

### Particles and effects

Waits for M3: the shared effects, limits from M2. Proposed: teo, silas.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 53 | GPU Particles | ? | built in | P1 | M | L/M/M | Many grains on the card; few on the processor instead | Same density, card time |
| 54 | CPU Particles | ? | built in | P1 | M | M/L/L | Small effects on the processor; 53 when dense | Game thread time |
| 55 | Particle Emitters | ? | built in | P0 → **P1** | M | L/M/L | Sources that can be used again, started by an event | Same on each replay, with a cap |
| 56 | Particle Collision | ? | built in | P1 | M | M/M/L | Grains that touch the scene; none on Low | A plain prop; no game state |
| 57 | Particle Trails | ? | built in | P1 | M | L/M/L | A trail; a flat picture instead | Unbroken, with an end |
| 58 | Ribbon Effects | ? | built in | P1 | M | L/M/L | A ribbon; same as 57 | As 57 |
| 59 | Billboard Particles | ? | built in | P0 → **P1** | L | L/M/L | Flat pictures that face the camera | Steady in every camera |
| 60 | Soft Particles | ? | built in or made by us | P1 | M | L/M/L | Soft edges against the ground; plain fade instead | No halos on the ground |
| 61 | Mesh Particles | ? → **Part** | built in | P1 | M | M/M/M | Small solid shapes, decoration; flat pictures on Low | Cap, and gone when far |
| 62 | Vector Fields | ? | built in | P2 | H | L/H/M | A field that moves the grains; simple curves instead | No rule touched; cost |
| 63 | Flipbook Animation | ? | built in | P0 → **P1** | M | L/M/M | A drawn sequence | Loop and end, size of the sheet |
| 64 | Sparks | ? → **Part** | made by us | P0 | L | L/M/L | Sparks, drawn | A burst that reads, short |
| 65 | Smoke | ? | made by us | P0 → **P1** | M | L/M/M | Smoke for the scene; flat on Low | Outline never hidden |
| 66 | Dust Clouds | ? → **Part** | made by us | P0 | M | L/M/M | Dust from what moves or lands | Cap and contrast |
| 67 | Fire Effects | ? | made by us | P1 | M | L/M/M | Imaginary fire, drawn | Reads; nothing simulated |
| 68 | Shockwaves | ? | made by us | P2 | L | L/M/L | An abstract ring | Short; no physics |
| 69 | Energy Beams | ? | made by us | P1 → **P3** | M | L/M/L | Imaginary light, looks only | Colour and faction read |
| 70 | Electrical Arcs | ? | made by us | P1 → **P3** | M | L/M/L | Imaginary arcs | No strong flicker |
| 71 | Embers | ? | made by us | P2 | L | L/M/L | Decorative embers; same as 64 | Cap |

### Breaking and wear, looks only

Waits for M3: a neutral shell, its four looks. Proposed: astra, mira, silas; dante in Unreal.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 72 | Destruction Physics | Part | built in | P1 → **P2** | H | H/M/M | Loose bits of scenery; not real metal | Plain scenes, repeatable, cost |
| 73 | Procedural Destruction | ? | built in or made by us | P2 | H | H/H/M | Variety of scenery; prepared states instead | No real failure is modelled |
| 74 | Mesh Fracturing | ? | built in | P1 → **P2** | H | M/M/M | Irregular bits, for the look | A plain prop, by eye |
| 75 | Voronoi Fracturing | ? | built in | P2 | M | M/M/M | Irregular decorative parts; made in Blender instead | Never a cube pattern; cap |
| 76 | Mesh Deformation | ? | built in | P0 → **P1** | H | M/M/M | Shell that changes shape; swap of prepared shapes first | Looks read; not a Nanite mesh |
| 77 | Metal Bending | ? | made outside or made by us | P0 | H | L/M/M | A bent panel prepared beforehand, not computed | Three views, same materials |
| 78 | Plastic Deformation | ? | none | P3 | H | H/H/H | Lasting change of shape, looks only; no solver | The look stays |
| 79 | Soft Body Physics | ? | add-on | P3 | H | H/H/M | Soft matter for cloth or scenery; a clip instead | Only if an asset needs it |
| 80 | Rigid Body Physics | Part | built in | P1 | M | M/M/L | Loose props that move | Decorative prop, cap |
| 81 | Progressive Damage | Part | made by us | P0 | M | L/L/M | Intact, marked, bent, missing, as looks | All the looks, in order |
| 82 | Collision Deformation | ? | made by us | P0 → **P2** | M | L/M/M | A look that changes on an event, plain prop | Repeatable on an abstract event |
| 83 | Persistent Damage | ? | made by us | P0 → **P2** | M | L/L/M | The worn look is kept | Saved and loaded as a look |
| 84 | Debris Simulation | Part | built in or made by us | P1 | M | M/M/M | Decorative bits with a cap | Cost; gone when far |
| 85 | Fragmentation | ? | built in | P1 → **P2** | M | M/M/M | Prepared fragments; a swap instead | No equal cubes |
| 86 | Structural Collapse | Part | built in or made by us | P2 | H | M/M/M | A prepared fall of scenery | Replay by eye; no real model |
| 87 | Armor Detachment | ? | made by us | P1 | M | M/M/M | Decorative panels that are missing | Its look apart from salvage |
| 88 | Damage States | Part | made by us | P0 | M | L/L/M | The four looks of the shell | Intact, marked, bent, missing |
| 89 | Damage Mask | ? | made by us | P0 → **P1** | M | L/M/M | Where the wear goes | Stays in its place |
| 90 | Dissolve Shader | ? | made by us | P2 | M | L/M/L | A thing fades away; plain fade instead | No jump; restart |
| 91 | Dynamic Damage Decals | ? | built in | P1 | M | M/M/M | Marks on the scene, used again | Cap, and how long they last |
| 92 | Bullet Holes | ? | built in | P2 | L | L/L/M | Stylised marks, no detail of real effects | Same as 91 |
| 93 | Scorch Marks | ? | built in | P1 | L | L/L/M | Blackened patches | Different by material |
| 94 | Surface Scratches | ? | made outside or made by us | P0 | L | L/L/M | Decorative scratches | Turntable, low light |

### Air and places

Waits for M3: scene, materials, limits. Proposed: rex, astra, teo.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 95 | Volumetric Fog | ? | built in | P2 | M | L/H/M | Lit fog; 97 on Low | The view at 54 m, and cost |
| 96 | Distance Fog | ? | built in | P1 | L | L/L/L | Haze far away | Reads, nothing cut off |
| 97 | Height Fog | ? | built in | P1 | L | L/L/L | Low haze; same tool as 96 | Steady horizon, A/B |
| 98 | Atmospheric Scattering | ? → **Written** | built in | P1 | M | L/M/L | The sky scatters light; a still sky instead | Palette and sky agree |
| 99 | Sky Rendering | Part | built in | P0 | M | L/M/L | Sky and its light | No backdrop that clashes |
| 100 | Volumetric Clouds | ? | built in | P3 | H | L/H/H | Solid clouds; flat ones instead | Only if measured |
| 101 | Dynamic Skybox | ? | built in or made by us | P2 | M | L/M/L | A sky that changes; still on Low | Light changes without pumping |
| 102 | Weather System | ? | made by us | P2 | H | M/M/M | Weather sets, looks only | Each one reads, and resets |
| 103 | Wind Simulation | ? | built in or made by us | P2 | M | L/M/L | Things move in the wind, looks only | Off when far |
| 104 | Sandstorms | ? | made by us | P2 | M | L/M/M | A sand storm, drawn | A least visibility, a switch |
| 105 | Dust Storms | ? | made by us | P2 | M | L/M/M | Dust in the air; same as 104 | As 104 |
| 106 | Rain Effects | ? | made by us | P2 | M | L/M/M | Rain to be seen | Cost and reading |
| 107 | Wet Surfaces | ? | made by us | P2 | M | L/M/L | Wet surfaces by roughness | Not too shiny |
| 108 | Puddles | ? | made by us | P2 | M | L/M/L | Puddles; a capture on Low | No jagged edge |
| 109 | Day/Night Cycle | ? | made by us | P3 | H | M/M/M | Day and night; fixed hours first | Both read |
| 110 | Terrain Blending | ? | built in | P1 | M | L/M/M | Ground materials that blend | No hard line |
| 111 | Environmental Decals | ? | built in | P1 | M | L/M/M | Signs and variety on the scene | Cap, believable size |
| 112 | Procedural Terrain | ? | built in | P2 | H | M/H/M | Ground made by rules; by hand instead | Same each time; cost |
| 113 | Ground Displacement | ? | built in | P3 | H | L/H/M | Ground relief, looks only; baked instead | Physics never changes |

### Fight effects, looks only

Waits for M3: the game's events, the shared effects; no rule of the game. Proposed: teo, lena, astra.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 114 | Muzzle Flash | ? → **Part** | made by us | P0 | L | L/M/L | The flash of a shot, decoration | Short, reads |
| 115 | Projectile Trails | ? | made by us | P1 | M | L/M/L | An abstract trail, already animated | Same as 57 |
| 116 | Bullet Tracers | ? | made by us | P1 | L | L/M/L | The line that says who shoots; no real path | Reads at distance |
| 117 | Laser Beams | ? | made by us | P1 → **P3** | M | L/M/L | An imaginary line of light | Same as 69 |
| 118 | Impact Effects | ? → **Part** | made by us | P0 | M | L/M/M | A different answer for each surface | Plain prop, art review |
| 119 | Impact Flashes | ? | made by us | P0 | L | L/M/L | A very short light | Does not cover the HUD |
| 120 | Explosion Effects | ? | made by us | P1 | M | L/M/M | An imaginary burst, drawn | Nothing measured; cap |
| 121 | Shield Effects | ? | made by us | P1 → **P3** | M | L/M/L | An imaginary barrier | Contrast, low cover |
| 122 | Energy Distortion | ? | made by us | P2 | M | L/M/L | Waves, looks only | Same as 51 |
| 123 | Blast Wave | ? | made by us | P2 | L | L/M/L | A drawn ring; nothing spreads | Same as 68 |
| 124 | Fireball | ? | made by us | P1 → **P2** | M | L/M/M | Imaginary fire | Same as 67 |
| 125 | Ricochet Effects | ? | made by us | P2 | L | L/M/L | A spark on an event | Same as 64 |
| 126 | Armor Penetration Effects | ? | made by us | P2 → **Out** | L | L/L/L | An abstract sign | No look needs it |
| 127 | Bullet Impact Decals | ? | built in | P1 | L | L/L/M | Stylised patches | Same as 91 |
| 128 | Camera Shake | ? | built in | P1 | L | L/L/L | The picture shakes; optional | Down to zero by option |
| 129 | Hit Flash | ? | made by us | P0 | L | L/L/L | A tint on a game event | No strobe: three a second at most |
| 130 | Heat Distortion | ? | made by us | P2 | M | L/M/L | Trembling air | Same as 52 |
| 131 | Rocket Exhaust | ? | made by us | P2 → **P3** | M | L/M/L | Decorative trail, animated | Same as 57 |
| 132 | Engine Exhaust | ? | made by us | P1 | M | L/M/M | Smoke or steam of an engine | Same as 65, cap |
| 133 | Missile Trails | ? | made by us | P2 → **P3** | M | L/M/L | Decorative trail, animated | Same as 57 |

### Drawing and reflections

Waits for M1: a steady build; M2: settings. Proposed: silas, dante.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 134 | Forward Rendering | ? | built in | P3 | H | M/M/M | The other renderer, without Lumen, Nanite and virtual shadows | Not two renderers without proof |
| 135 | Forward+ Rendering | ? | none | P3 | H | M/M/M | Not a mode of this engine; use 136 | The reason is written |
| 136 | Deferred Rendering | Set → **Default** | built in | P0 | M | M/M/M | The common base | Same picture on both machines |
| 137 | Real-Time Rendering | Written | built in | P0 | L | M/M/M | Drawn while one plays | Frame time |
| 138 | Rasterization | Written | built in | P0 | L | M/M/M | How shapes are drawn | Frame time |
| 139 | Ray Tracing | ? | built in | P3 | H | M/H/H | Optional light and reflections; captures instead | RTX 4070 only, look and cost |
| 140 | Path Tracing | ? | built in | P3 | H | M/H/H | Still reference pictures; never in play | Offline only |
| 141 | SSR | ? | built in | P1 | M | L/M/M | Reflections on the screen; a capture instead | No holes, no glitter |
| 142 | Reflection Probes | ? | built in | P0 → **P1** | M | L/L/M | Reflections captured beforehand; the sky instead | Turntable of three materials |
| 143 | Planar Reflections | ? | built in | P3 | H | M/H/H | A second view, mirrored; captures instead | Only if a scene needs it |
| 144 | Cubemap Reflections | ? | built in | P0 → **P1** | M | L/L/M | The surroundings, mirrored; same as 142 | As 142 |
| 145 | Image-Based Lighting | Part | built in | P0 | M | L/M/M | Light taken from the sky picture | Grey card and metal agree |
| 146 | Render Passes | Written | built in | P1 | M | L/M/M | The steps of a frame; no change to the engine | Card time by step |
| 147 | Render Targets | ? | built in | P1 | M | M/M/M | Pictures for garage and HUD; still ones on Low | Limit how often, and memory |
| 148 | Depth Buffer | Written | built in | P0 | L | L/L/M | Depth, needed by the engine | Order of objects and marks |
| 149 | Stencil Buffer | ? | built in | P1 | M | L/M/L | Masks for what is selected | Outline of plain objects |
| 150 | G-Buffer | Set → **Default** | built in | P0 | L | L/M/M | What the materials write | Checked by step |
| 151 | Physically Based Shading | Part | built in | P0 | M | L/M/M | Same as 18 | As 18 |

### 3D modelling

Waits for M3: passport and licence of each asset. Proposed: mira, silas, astra.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 152 | Hard Surface Modeling | Part | made outside | P0 | M | L/L/L | Hard shapes, made in Blender | Outline from three views |
| 153 | High Poly | ? | made outside | P1 | M | L/L/L | Dense master for baking, never shipped | Bake and licence |
| 154 | Low Poly | Part | made outside | P0 | M | L/L/L | Light mesh for play | Compared by distance |
| 155 | Retopology | ? | made outside | P0 → **P1** | H | L/L/L | Clean surface for what bends | Wireframe, the looks |
| 156 | UV Mapping | ? | made outside | P0 → **P1** | M | L/L/L | Coordinates for textures | Even checker |
| 157 | UV Unwrapping | ? | built in | P0 → **P1** | M | L/L/L | Laying surfaces flat; part of 156 | No overlap unless wanted |
| 158 | Texture Baking | ? | made outside | P0 → **P1** | M | L/L/M | Relief and hollows baked | No projection faults |
| 159 | Mesh Optimization | Part | built in | P0 | M | ↘/↘/↘ | Fewer triangles and pieces | A/B of frame and outline |
| 160 | Mesh Instancing | Written → **Part** | built in | P0 | M | ↘/↘/L | One shape drawn many times | Fewer things to draw |
| 161 | Mesh LOD | ? | built in | P0 | M | ↘/↘/↘ | Plainer shapes far away | 10, 25 and 54 m, no jumps |
| 162 | Boolean Modeling | ? | built in | P2 | M | L/L/L | Shapes cut with shapes, offline | Clean wireframe |
| 163 | Beveling | ? → **Part** | built in | P0 | M | L/L/L | Softened edges | The edge catches light |
| 164 | Chamfering | ? → **Part** | made outside or built in | P0 | M | L/L/L | Same as 163 | As 163 |
| 165 | Modular Modeling | Part | made outside or made by us | P0 | M | M/M/M | Parts for the look, added | They line up |
| 166 | Procedural Modeling | ? | add-on | P2 | H | M/M/M | Decoration made by rules, offline | Repeatable, approved asset |
| 167 | Kitbashing | Part | made outside | P1 | M | L/L/M | Approved shapes used again | Origin, and the faction's style |
| 168 | Vertex Painting | ? | built in | P1 | M | L/M/L | Mask painted on the mesh | Three views, A/B |
| 169 | Trim Sheets | ? | made outside | P1 | M | L/L/↘ | One texture for many strips | Even detail, seams |
| 170 | Texture Atlas | ? | made outside | P1 | M | ↘/↘/↘ | One shared texture sheet | No bleeding |
| 171 | Geometry Nodes | ? | made outside | P2 | H | L/L/L | Rules in Blender, offline | Exports without an add-on |

### Shaders

Waits for M3: master materials, limits. Proposed: silas, teo.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 172 | Vertex Shader | Written | built in | P1 | M | L/M/L | Small moves of the surface, looks only | Outline A/B, no physics |
| 173 | Fragment Shader | Written | built in | P0 | M | L/M/L | How each pixel is coloured | Shader cost |
| 174 | Compute Shader | ? | built in | P3 | H | M/H/M | Own computing on the card; the engine's tools instead | None without a gain |
| 175 | Geometry Shader | ? | none | P3 | H | M/H/M | An extra stage; shapes made in Blender instead | Left out unless needed |
| 176 | Shader Graph | ? | built in | P0 | M | L/M/M | Shared material graphs | Master, instances, variants |
| 177 | Fresnel Effect | ? | built in | P1 | L | L/L/L | Light at the rim; a flat tint instead | Edge reads, no glow |
| 178 | Dissolve Effect | ? | made by us | P2 | M | L/M/L | Same as 90 | As 90 |
| 179 | Hologram Shader | ? | made by us | P2 | M | L/M/L | A decorative science-fiction look | Text and flicker |
| 180 | Outline Shader | ? | made by us | P1 | M | L/M/M | Edge around what is selected | In light and in shade |
| 181 | X-Ray Shader | ? | made by us | P2 → **P3** | M | L/M/M | Selection seen through things | It would tell more than the eye sees |
| 182 | Force Field Shader | ? | made by us | P1 → **P3** | M | L/M/L | An imaginary barrier; same as 121 | As 121 |
| 183 | Distortion Shader | ? | built in or made by us | P2 | M | L/M/L | Same as 51 | As 51 |
| 184 | Noise Shader | ? | built in | P1 | M | L/M/L | Variety on a surface; a cheap texture instead | Not too noisy |
| 185 | Water Shader | ? | built in | P3 | H | M/H/M | Water in a scene; a plain material instead | Only if a scene needs it |
| 186 | Decal Shader | ? | built in | P1 | M | L/M/M | Material of 91 | As 91 |
| 187 | Vertex Displacement | ? | built in | P1 | M | L/M/M | Surface moved, looks only; prepared shape instead | Steady outline, no collision |
| 188 | UV Animation | ? | built in | P1 | L | L/L/L | A texture that slides | Steady timing |
| 189 | Tessellation | ? | built in | P3 | H | M/H/H | Finer surface; prepared shapes instead | High only, after an A/B |
| 190 | Cel Shading | Out | made by us | P3 | M | L/M/L | The former style, withdrawn | Not brought back |
| 191 | Depth Fade | ? | built in | P1 | L | L/M/L | Same as 60 | As 60 |

### Animation

Waits for M3: the movements the game already has. Proposed: mira, silas, dante.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 192 | Skeletal Animation | ? | built in | P1 → **P2** | H | M/M/M | Shapes moved by bones; still ones on Low | Three views |
| 193 | Rigging | ? | built in | P1 → **P2** | H | M/M/L | Bones and pivots | Export, and back to rest |
| 194 | Skinning | ? | built in | P1 → **P2** | M | M/M/M | Mesh tied to bones | No broken joint |
| 195 | Inverse Kinematics | ? | built in | P1 → **P2** | H | M/M/L | Legs that find the ground; clips instead | Feet do not slide |
| 196 | Forward Kinematics | ? | built in | P1 | M | M/L/L | Poses by order | No jerks |
| 197 | Procedural Animation | ? | built in or made by us | P1 → **P2** | H | M/M/L | A pose from the state the game has | Same on each replay |
| 198 | Physics-Based Animation | ? | built in | P2 | H | M/M/L | Loose secondary movement | Cap, off when far |
| 199 | Animation Blending | ? | built in | P1 → **P2** | M | M/L/L | From one clip to another | No jump |
| 200 | Blend Trees | ? | built in | P1 → **P2** | M | M/L/L | Same as 199 | As 199 |
| 201 | Animation State Machine | ? | built in | P1 → **P2** | M | M/L/L | States for the eye | Changes and restart |
| 202 | Morph Targets | ? | built in | P0 → **P1** | H | M/M/M | Shape changes, not on a Nanite mesh; a swap first | Looks read, nothing crosses |
| 203 | Blend Shapes | ? | built in | P0 → **P1** | H | M/M/M | Same as 202 | As 202 |
| 204 | Secondary Motion | ? | built in | P2 | M | M/M/L | Accessories that follow | Distance and cap |
| 205 | Suspension Animation | ? → **Part** | made by us | P1 | M | M/L/L | The body settles on its wheels, for the eye | Nothing crosses |
| 206 | Track Animation | ? | made by us | P1 → **P2** | M | L/M/L | The track's texture runs | Agrees with the speed |
| 207 | Wheel Animation | ? → **Written** | built in or made by us | P1 | M | M/L/L | Wheels turn | Agree with the speed |
| 208 | Ground Alignment | ? | made by us | P1 | M | M/L/L | The machine seems to touch the ground | Does not float or sink |
| 209 | Foot IK | ? | built in | P1 → **P2** | H | M/M/L | Feet on uneven ground; same as 195 | By distance |
| 210 | Turret Tracking | ? → **Written** | made by us | P2 | M | M/L/L | The turret's look follows the state the game has; nothing new | The picture agrees with the state |
| 211 | Recoil Animation | ? | made by us | P2 | L | L/L/L | A drawn jerk, not physical | Comfort |

### Speed and memory

Waits for M2: a repeatable reading. Proposed: silas, quinn, pip.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 212 | LOD | ? | built in | P0 | M | ↘/↘/↘ | Less detail far away | Three distances, frame time |
| 213 | HLOD | ? | built in | P2 | H | ↘/↘/M | Groups of still things, far away | A/B in a town |
| 214 | Occlusion Culling | ? | built in | P1 | M | ↘/↘/L | Hidden things are not drawn | Route through a town, no jumps |
| 215 | Frustum Culling | Written | built in | P0 | L | ↘/↘/L | What is out of view is not drawn | Read by camera |
| 216 | Distance Culling | ? | built in | P1 | M | ↘/↘/↘ | Small decoration off when far | Never the game's or the HUD's |
| 217 | GPU Instancing | Written → **Part** | built in | P0 | M | ↘/↘/L | The same mesh drawn many times | Things to draw, A/B |
| 218 | Draw Call Batching | Part | built in | P0 | M | ↘/↘/L | Fewer things sent to the card | Things to draw and materials, A/B |
| 219 | Texture Streaming | ? | built in | P0 → **P1** | M | M/↘/↘ | Textures loaded by need | No late texture |
| 220 | Mipmapping | ? | built in | P0 → **P1** | L | L/↘/M | Smaller copies of a texture | Checker, far |
| 221 | Texture Compression | ? | built in | P0 → **P1** | L | L/↘/↘ | Smaller textures in memory | Look, and memory |
| 222 | Shader Optimization | ? | made outside or made by us | P0 | M | ↘/↘/↘ | Fewer variants, simpler materials | Cost and hitches, A/B |
| 223 | Dynamic Resolution | ? | built in | P1 | M | L/↘/↘ | Picture scale that adapts; 224 instead | Steady 3D picture and HUD |
| 224 | Resolution Scaling | ? | built in | P0 → **P1** | L | L/↘/↘ | Picture scale, same screen size | Same route |
| 225 | GPU Culling | ? | built in | P2 | H | ↘/↘/M | The card picks what to draw | A/B without Nanite |
| 226 | Object Pooling | ? | made by us | P1 | M | ↘/L/M | Effects used again and not made anew | No spikes |
| 227 | Particle Budget | ? | built in | P0 → **P1** | M | ↘/↘/↘ | Caps for all and for each preset | Worst burst, fixed scene |
| 228 | Polygon Budget | Part | made outside or made by us | P0 | M | ↘/↘/↘ | A limit on detail | Triangles, things to draw, outline |
| 229 | VRAM Budget | Part | built in | P0 | M | L/↘/↘ | A limit on video memory | Peak of the whole card |
| 230 | GPU Frame Time | Part | built in | P0 | M | L/L/L | The card's time | Half, 95 and 99 in 100, and log |
| 231 | CPU Frame Time | Part | built in | P0 | M | L/L/L | The processor's time | Threads, and log |
| 232 | Overdraw | ? | built in | P0 | M | L/↘/L | See-through layers on top of each other | Seen in a picture of its own |
| 233 | Impostor Rendering | ? | made outside or made by us | P2 | H | ↘/↘/M | A flat picture far away; 213 instead | Outline at 54 m |
| 234 | VRS | ? | built in | P3 | M | L/↘/L | Less work where the eye does not look | Contrast first |

### Clean edges and picture scale

Waits for M2: settings, a route in motion. Proposed: silas, quinn.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 235 | FXAA | ? | built in | P0 → **P1** | L | L/L/L | Cheap clean edges | Edges and HUD |
| 236 | MSAA | ? | built in | P3 | M | L/H/H | Clean edges of the other renderer | Renderer not changed for it |
| 237 | TAA | ? | built in | P1 | L | L/M/M | Clean edges over several frames | No ghosts in motion |
| 238 | SMAA | ? | none | P3 | M | L/M/L | Not built in; use 235 or 237 | No add-on without a reason |
| 239 | SSAA | ? | built in | P3 | L | L/H/H | Drawn larger, for stills | Offline still |
| 240 | TAAU | ? | built in | P1 | M | L/M/M | Smaller picture made larger over frames | Route in motion |
| 241 | NVIDIA DLSS | ? | add-on | P3 | H | L/M/M | NVIDIA's add-on; the engine's own first | Licence, version, trial |
| 242 | AMD FSR | ? | add-on | P2 | H | L/M/M | AMD's add-on; the engine's own first | Works with 5.8 |
| 243 | Intel XeSS | ? | add-on | P3 | H | L/M/M | Intel's add-on; the engine's own first | Version, in motion |
| 244 | Frame Generation | ? | add-on | P3 | H | M/M/M | Invented frames; never counted as speed | Delay; real frames apart |
| 245 | Temporal Reprojection | ? → **Default** | built in | P1 | M | L/M/M | What 237 and 240 rest on | Ghosts and holes |

### Art direction

Waits for M3: the Art Bible, the trial of #281. Proposed: astra, mira, kai, vera.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 246 | Visual Fidelity | Paper | made outside | P0 | M | L/L/L | Quality that agrees with the references | Board accepted |
| 247 | Photorealism | Paper | made outside | P1 → **P0** | H | L/M/M | Surfaces and light as in a photograph, not a simulation | Turntable, three lights |
| 248 | Stylized Realism | Paper | made outside | P0 | M | L/L/L | Bold shapes that read at a glance | Three factions told apart |
| 249 | Environmental Storytelling | Paper | made outside | P1 | M | L/M/M | The place tells its story | Reads without text |
| 250 | Visual Hierarchy | Paper | made outside | P0 | M | L/L/L | What the eye sees first | Blind trial, #281 |
| 251 | Silhouette Readability | Paper | made outside | P0 | M | L/L/L | Shapes that differ | 10, 25 and 54 m, against the light |
| 252 | Color Palette | Paper | made outside | P0 | M | L/L/L | Each faction's colours | Blind trial, not colour alone |
| 253 | Material Variation | Paper | made outside or made by us | P0 | M | L/M/M | Surfaces that differ | Three lights |
| 254 | Surface Weathering | Paper | made outside or made by us | P0 | M | L/M/M | Wear that has a cause | Turntable, not even |
| 255 | Edge Wear | Paper | made outside | P1 | L | L/L/M | Worn edges | Low light |
| 256 | Dirt Accumulation | Paper | made outside or made by us | P1 | M | L/M/M | Dirt by degrees | Never random |
| 257 | Rust | Paper | made outside or made by us | P1 | L | L/M/M | Rust, drawn; none on Martians | Not everywhere |
| 258 | Grunge | Paper | made outside | P1 | L | L/L/M | Controlled unevenness | Not too much small detail |
| 259 | Micro Details | Paper | made outside | P0 | M | L/M/M | Detail close up | Garage and zoom |
| 260 | Macro Details | Paper | made outside | P0 | M | L/L/L | Volumes that read far away | 54 m and from above |
| 261 | Visual Consistency | Paper | made outside | P0 | M | L/L/L | The same rules of light and scale | Passport of the asset |
| 262 | Visual Clutter | Paper | made outside | P0 | M | ↘/↘/L | Less noise | A task of finding things |
| 263 | Combat Readability | Paper | made outside or made by us | P0 | M | L/L/L | Order of what the eye reads in a fight | Blind play, accessibility |

### Screen

Waits for M3: the HUD of #394, the game's state. Proposed: lena, ilan, quinn.

| # | Technology | Today | In Unreal | Priority | Effort | Cost | What it is here, and what instead | Passes if |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 264 | HUD Animation | Part | built in | P1 | M | L/L/L | HUD changes; still on Low | Reads; fewer movements |
| 265 | World Space UI | ? | built in | P1 → **P2** | M | M/M/M | Words in the world; plain text instead | Three cameras |
| 266 | Diegetic UI | Paper | built in or made by us | P2 | M | M/M/M | A screen inside the scene; the plain HUD instead | Contrast |
| 267 | Damage Indicators | Part | made by us | P0 | M | L/L/L | State of a part, as an icon | Clear, not colour alone |
| 268 | Floating Damage Numbers | ? | made by us | P3 | L | L/L/L | Numbers; optional, off | Not over the HUD |
| 269 | Target Highlighting | Paper | made by us | P1 | M | L/M/L | What is selected in the game stands out | Reads, a switch |
| 270 | Selection Outline | ? | made by us | P1 | M | L/M/L | Edge of what is selected; same as 180 | As 180 |
| 271 | Health Bar Animation | Part | built in or made by us | P1 | M | L/L/L | Bars that follow the game's state | Accessibility, restart |
| 272 | Holographic Interface | Paper | made by us | P2 | M | L/M/L | A science-fiction look for the HUD | Steady text |
| 273 | Minimap Rendering | ? | built in | P2 | M | M/M/M | A drawn map; a still texture on Low | Drawn rarely, frame time |
| 274 | Directional Indicators | Paper → **Part** | made by us | P1 | M | L/L/L | Where a warning is | Three cameras |
| 275 | Screen Space Effects | ? | built in or made by us | P1 | M | L/M/L | An abstract answer on the screen | HUD never covered |
| 276 | UI Transitions | ? | built in | P1 | M | L/L/L | Fades between screens | Fewer movements; no delay |
