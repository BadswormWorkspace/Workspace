# Rubble look sheet by material (#86)

One 0.5 m rubble cube per material, whole and cut, for the owner's judgement of
the look. No game code and no new shader.

![The sheet](rubble/rubble-sheet.jpg)

## The command

From `projects/scrap-arena/game/`, with `blender` for Blender 5.3:

```
blender -b --factory-startup -P ../art/rubble/build_rubble_sheet.py -- <out folder>
```

It writes `rubble-sheet.png`, saved here as JPEG.

## What the sheet shows

| Kind | Whole | In the cut |
| --- | --- | --- |
| metal | a bale of folded plates, bolts, the end of an I section and a pipe | the edges of the crushed sheets on bright steel |
| concrete | a broken block with ribbed reinforcing bars | stones |
| wood | three crossed courses of snapped planks | pale timber |
| rubber | three lengths of tyre with their tread | pale plies with the ends of the steel cords |

The diamonds are those of `game/scripts/workshop/salvage_marker.gd`: green over
debris with a module, yellow over scrap only. The rubble design
(`docs/scrap-arena/chains-and-materials-design.md`, "Rubble") gives the rubble
no marker: its colour shows the kind, distinct from the two.

## Colours

| Kind | Colour (sRGB, 0 to 1) | Source |
| --- | --- | --- |
| metal | 0.34, 0.34, 0.35 | `game/data/materials/steel.tres` |
| concrete | 0.58, 0.56, 0.52 | `game/data/materials/concrete.tres` |
| wood | 0.50, 0.31, 0.15 | proposed here: the game has no wood material |
| rubber | 0.21, 0.21, 0.23 | proposed here: the game has no rubber material |

## The owner's answer

In mira-artist's chat on 2026-12-30, asked whether the wood and rubber colours
are right: "si vanno bene" (yes, they are fine).

## Brick rubble stays red

A brick piece yields concrete, and the brick material is red. Asked whether its
rubble should be grey concrete or stay red, the owner answered in the
producer's chat on 2026-12-30: "Restano rosse" (they stay red), as the producer
reports it.

## Limits

- The cubes are drawn as a look to aim at. In the game a rubble cube is what a
  thrown cube fragment becomes, cut from the piece's own model; these shapes are
  not made that way.
- Rendered without the low-down dirt of the preview material, which would cover
  most of a 0.5 m cube. The game's surface materials have their own
  `dirt_height`.
- Seen close. How the four kinds read at play distance is not checked.
