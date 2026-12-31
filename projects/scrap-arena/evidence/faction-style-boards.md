# Faction style boards (#209)

**Status:** first round composed; the owner has not chosen yet.

Three boards, one per faction, of one machine: four large wheels, a low hood, a
closed cab, an engine deck and a turret on the roof. Images only: no models and
no game work follow from them.

| Board | File |
| --- | --- |
| Outside the cities | `faction-boards/board-raiders.jpg` |
| Fortress cities | `faction-boards/board-fortress.jpg` |
| Space | `faction-boards/board-space.jpg` |
| Picture 3 of each, side by side | `faction-boards/compare.jpg` |

Picture 3 is large on each board because the three pictures with that number
share their pose and layout, so they compare. The other pictures stay under it.

## How they were made

Local ComfyUI, `flux1-schnell-fp8`, no paid service. One job per faction, four
pictures each, 1344x896, 4 steps, `euler`/`simple`, seed 20900 in all three.
Only the style sentences of the prompt differ. The job folders
(`jobs/night/faction-board-*-01`) are local and not in the repository.
`faction-boards/build_boards.py` composes the boards; it also paints out the
black bands and the invented logos and signatures the model added.

Character, shapes, colours and weapons come from the partner's suggestions in
`direction.md` (PR #194), which are not the owner's decisions.

## Where the pictures fall short of the prompt

- Outside the cities: little asymmetry, and no clear spikes, ram blade or
  flamethrower. It reads as a rugged expedition truck more than a raider.
- Space: flat plates more than curves, and no floating parts.
- Fortress cities: no clear front shield or missile pods on picture 3.
- Some of the unused pictures have six wheels, and some carry garbled lettering.

## Prompts

### Outside the cities

> Vehicle concept art, three-quarter front view from the left, the whole vehicle in frame. A four-wheeled armoured combat off-road vehicle with four large wheels, a short low hood at the front, a two-seat closed cab in the middle, an engine deck at the back and one weapon turret on the roof. Style: wasteland raiders from outside the cities, Mad Max. Chaotic and asymmetric, welded salvage scrap, spikes, exhaust pipes, bare engine, a ram blade on the nose and a flamethrower turret. Colours rust, sand and chipped paint. The machine is built of chunky block-like modules. Flat cel shading with hard shadow bands and bold ink outlines, the same isometric game art style, plain off-white background. No people, no text, no logos.

### Fortress cities

> Vehicle concept art, three-quarter front view from the left, the whole vehicle in frame. A four-wheeled armoured combat off-road vehicle with four large wheels, a short low hood at the front, a two-seat closed cab in the middle, an engine deck at the back and one weapon turret on the roof. Style: a fortress city's defence force. Order and control, square and symmetric, thick bolted armour plates, a front shield, a cannon and missile pods on the turret. Colours grey and blue with yellow markings and white lights. The machine is built of chunky block-like modules. Flat cel shading with hard shadow bands and bold ink outlines, the same isometric game art style, plain off-white background. No people, no text, no logos.

### Space

> Vehicle concept art, three-quarter front view from the left, the whole vehicle in frame. A four-wheeled armoured combat off-road vehicle with four large wheels, a short low hood at the front, a two-seat closed cab in the middle, an engine deck at the back and one weapon turret on the roof. Style: a cold space faction that comes down to take. Smooth curved hull, sleek seamless panels, parts floating slightly apart from the body, an energy laser emitter turret. Colours black and white with one violet light. The machine is built of chunky block-like modules. Flat cel shading with hard shadow bands and bold ink outlines, the same isometric game art style, plain off-white background. No people, no text, no logos.
