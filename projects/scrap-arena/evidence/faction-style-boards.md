# Faction style boards (#209)

**Status:** done. The owner chose on 2026-12-31 and the three boards are composed.

The images are not in the repository: the owner's rule is that no asset goes to
GitHub. They are in the asset store, under
`projects/scrap-arena/evidence/faction-boards/`.

| Board | File | Chosen picture | Job |
| --- | --- | --- | --- |
| Outside the cities | `faction-boards/board-raiders.jpg` | 5 (2, 3 and 4 kept too) | `faction-board-raiders-04` |
| Fortress cities | `faction-boards/board-fortress.jpg` | 2 | `faction-board-fortress-03` |
| Space | `faction-boards/board-space.jpg` | 1 | `faction-board-space-03` |
| The three chosen, side by side | `faction-boards/compare.jpg` | | |

Each board shows the chosen picture large and three others of the same job
under it. `faction-boards/all-latest.jpg` has all six of the jobs of the second
and third rounds, except that its raiders row is the one before the cel redraw.

Images only: no models and no game work follow from the boards.

## How they were made

Local ComfyUI, `flux1-schnell-fp8`, no paid service, 1344x896, 4 steps,
`euler`/`simple`. The job folders (`jobs/night/faction-board-*`) are local and
not in the repository. `faction-boards/build_boards.py` composes the boards.

The first round drew one machine (four large wheels, a low hood, a closed cab,
an engine deck and a turret on the roof) in three styles, with only the style
sentences differing and the same seed. The owner found the three too alike.

Character, shapes, colours and weapons come from the partner's suggestions in
`direction.md` (PR #194), which are not the owner's decisions.

## Where the chosen pictures fall short

- They are three drawings, not one machine in three styles.
- Fortress cities: the riot shields read as bulkheads, and the lettering is
  garbled.
- Space: none of the energy shields asked for appeared.
- Each is one view: the other sides are not designed.

## The rounds

The raiders were first chosen as picture 3 of `faction-board-raiders-02`, which
was painted rather than cel shaded. Redrawing that picture from itself
(`faction-board-raiders-03`) kept the painted look; drawing the subject again,
with the drawing style first in the prompt, gave cel (`faction-board-raiders-04`).

What the owner asked between the rounds:

- after the first: push further, more armour, tech and shields, since the three
  looked too alike, without transforming the machine completely;
- after the second: take the fortress cities toward Ghost in the Shell, Patlabor
  and anime of that kind (the designs are original), and six more versions of
  the space faction.

The later rounds give up part of "one machine": the three chosen share four
large wheels, a cab and a roof weapon, not one body.

## Prompts

### Outside the cities

> Vehicle concept art, three-quarter front view from the left, the whole vehicle in frame. A four-wheeled armoured combat off-road vehicle with four large wheels, a short low hood at the front, a two-seat closed cab in the middle, an engine deck at the back and one weapon turret on the roof. Style: wasteland raiders from outside the cities, Mad Max. Chaotic and asymmetric, welded salvage scrap, spikes, exhaust pipes, bare engine, a ram blade on the nose and a flamethrower turret. Colours rust, sand and chipped paint. The machine is built of chunky block-like modules. Flat cel shading with hard shadow bands and bold ink outlines, the same isometric game art style, plain off-white background. No people, no text, no logos.

### Fortress cities

> Vehicle concept art, three-quarter front view from the left, the whole vehicle in frame. A four-wheeled armoured combat off-road vehicle with four large wheels, a short low hood at the front, a two-seat closed cab in the middle, an engine deck at the back and one weapon turret on the roof. Style: a fortress city's defence force. Order and control, square and symmetric, thick bolted armour plates, a front shield, a cannon and missile pods on the turret. Colours grey and blue with yellow markings and white lights. The machine is built of chunky block-like modules. Flat cel shading with hard shadow bands and bold ink outlines, the same isometric game art style, plain off-white background. No people, no text, no logos.

### Space

> Vehicle concept art, three-quarter front view from the left, the whole vehicle in frame. A four-wheeled armoured combat off-road vehicle with four large wheels, a short low hood at the front, a two-seat closed cab in the middle, an engine deck at the back and one weapon turret on the roof. Style: a cold space faction that comes down to take. Smooth curved hull, sleek seamless panels, parts floating slightly apart from the body, an energy laser emitter turret. Colours black and white with one violet light. The machine is built of chunky block-like modules. Flat cel shading with hard shadow bands and bold ink outlines, the same isometric game art style, plain off-white background. No people, no text, no logos.

### faction-board-raiders-02

> Extreme Mad Max raider war machine, wildly exaggerated and asymmetric, built from junk. Improvised armour of car doors, road signs and corrugated sheet welded in crooked layers, a huge jagged scrap shield hanging on one side only, a giant toothed ram plough on the nose, long spikes everywhere, a skull on the grille, crooked smoking exhaust pipes, a bare supercharged engine sticking out, chains, a turret made of a flamethrower and harpoon. Rust brown, sand and peeling red paint. Underneath it is the same vehicle in every version: exactly four large wheels, two per side, a short low hood, a closed two-seat cab in the middle, an engine deck at the back and one turret on the roof.  Three-quarter front view from the left, the whole vehicle in frame. Flat cel shading with hard shadow bands and bold ink outlines, isometric game art style, plain off-white background, clean unmarked surfaces.

### faction-board-fortress-02

> Extreme fortress-city riot war machine, massively over-armoured and perfectly symmetric, a rolling bunker. A tall wide tower shield wall covering the whole front with a narrow vision slit, two more big flat shields on the flanks, thick layered square armour blocks, armoured skirts half covering the wheels, a heavy turret with twin cannons and two square missile launcher boxes, rows of white floodlights, radar dish. Dark steel grey and deep blue with bold yellow hazard stripes. Underneath it is the same vehicle in every version: exactly four large wheels, two per side, a short low hood, a closed two-seat cab in the middle, an engine deck at the back and one turret on the roof.  Three-quarter front view from the left, the whole vehicle in frame. Flat cel shading with hard shadow bands and bold ink outlines, isometric game art style, plain off-white background, clean unmarked surfaces.

### faction-board-space-02

> Extreme alien-looking science fiction war machine from space, sleek and futuristic. One continuous smooth curved white ceramic shell like a beetle carapace, separate curved armour plates levitating a short distance off the body, a large glowing violet hexagonal energy shield projected in front of the nose, glowing violet seams, hubless ring wheels with violet light inside, a turret with a long split-rail energy cannon and orbiting emitter rings. Gloss white and matte black with violet light. Underneath it is the same vehicle in every version: exactly four large wheels, two per side, a short low hood, a closed two-seat cab in the middle, an engine deck at the back and one turret on the roof.  Three-quarter front view from the left, the whole vehicle in frame. Flat cel shading with hard shadow bands and bold ink outlines, isometric game art style, plain off-white background, clean unmarked surfaces.

### faction-board-fortress-03

> Original mecha design in the manner of 1990s Japanese cyberpunk police anime, hand-painted cel animation look, clean thin line art, mechanical settei drawing. A city police tactical armoured vehicle: compact, engineered and believable, large smooth faceted armour panels with precise panel lines and hatches, a big riot shield mounted on the front and two folding shields on the flanks, a sensor head with round camera lenses, a turret with a long autocannon and a boxy missile pod, police light bar, small technical stencils, visible hydraulic actuators. Grey-white and deep navy blue with a few yellow markings and white lights. It has exactly four large wheels, two per side, a short low hood, a closed two-seat cab in the middle, an engine deck at the back and one turret on the roof. Three-quarter front view from the left, the whole vehicle in frame, flat cel shading, plain off-white background.

### faction-board-space-03

Six prompts in one job, one picture each. Picture 1 is:

> Flat 2D cel shaded anime game concept art with bold black ink outlines and hard shadow bands. An aggressive, menacing science fiction combat vehicle of a space faction: a low predatory wedge shaped like a manta ray, with swept blade wings of armour and a forked violet energy ram on the nose. It is an armed military off-road vehicle with exactly four large wheels, two per side, a clearly visible closed cab with a dark windscreen in the middle, a big weapon turret on the roof. Curved hard armour, gloss white and matte black with violet energy light. Three-quarter front view from the left, the whole vehicle in frame, plain off-white background.

### faction-board-raiders-04

Six pictures of one prompt, seeds 20931 to 20936:

> Flat 2D cel shaded anime game concept art with bold black ink outlines and hard shadow bands. A raider war truck built from scrap by outlaws of the wasteland: a huge round spiked scrap shield on the nose, a skull wrapped in a black hose on the flank, exhaust stacks and fuel tanks at the back. It has exactly four large off-road wheels, two per side, a closed cab in the middle, a gun turret on the roof. Rust brown, sand and peeling red paint, clean unmarked surfaces with no writing. Three-quarter front view from the left, the whole vehicle in frame, plain off-white background.
